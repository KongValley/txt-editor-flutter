#include "flutter_window.h"

#include <dwmapi.h>
#include <flutter/event_stream_handler_functions.h>
#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>

#include <optional>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif
#ifndef DWMWCP_ROUND
#define DWMWCP_ROUND 2
#endif

namespace {

constexpr char kMethodChannelName[] = "com.txteditor.txt_editor/platform";
constexpr char kIntentChannelName[] = "com.txteditor.txt_editor/intents";

std::wstring Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  int len = ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(),
                                  static_cast<int>(utf8.size()), nullptr, 0);
  if (len <= 0) return std::wstring();
  std::wstring out(static_cast<size_t>(len), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                        out.data(), len);
  return out;
}

std::string WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) return std::string();
  int len = ::WideCharToMultiByte(CP_UTF8, 0, wide.data(),
                                  static_cast<int>(wide.size()), nullptr, 0,
                                  nullptr, nullptr);
  if (len <= 0) return std::string();
  std::string out(static_cast<size_t>(len), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
                        out.data(), len, nullptr, nullptr);
  return out;
}

int GetSystemMetricForWindow(HWND hwnd, int index) {
  using GetSystemMetricsForDpiFn = int(WINAPI*)(int, UINT);
  static auto get_metrics_for_dpi = []() -> GetSystemMetricsForDpiFn {
    HMODULE user32 = ::GetModuleHandleW(L"user32.dll");
    if (!user32) return nullptr;
    return reinterpret_cast<GetSystemMetricsForDpiFn>(
        ::GetProcAddress(user32, "GetSystemMetricsForDpi"));
  }();
  if (get_metrics_for_dpi != nullptr && hwnd != nullptr) {
    const UINT dpi = FlutterDesktopGetDpiForMonitor(
        ::MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST));
    if (dpi > 0) {
      return get_metrics_for_dpi(index, dpi);
    }
  }
  return ::GetSystemMetrics(index);
}

bool RevealPathInExplorer(const std::string& path) {
  if (path.empty()) return false;
  std::wstring wide_path = Utf8ToWide(path);
  if (wide_path.empty()) return false;
  for (wchar_t& ch : wide_path) {
    if (ch == L'/') {
      ch = L'\\';
    }
  }
  PIDLIST_ABSOLUTE pidl = nullptr;
  HRESULT hr =
      ::SHParseDisplayName(wide_path.c_str(), nullptr, &pidl, 0, nullptr);
  if (FAILED(hr) || pidl == nullptr) {
    return false;
  }
  hr = ::SHOpenFolderAndSelectItems(pidl, 0, nullptr, 0);
  ::ILFree(pidl);
  return SUCCEEDED(hr);
}

UINT ResolveWindowsCodePage(const std::string& charset) {
  if (charset == "UTF-8") return CP_UTF8;
  if (charset == "GB18030" || charset == "GBK" || charset == "GB2312") {
    return ::IsValidCodePage(54936) ? 54936 : 936;
  }
  if (charset == "Big5") return 950;
  if (charset == "Shift_JIS") return 932;
  if (charset == "ISO-8859-1") return 28591;
  return CP_UTF8;
}

bool DecodeBytesWithCodePage(const std::vector<uint8_t>& bytes,
                             UINT code_page,
                             bool report_errors,
                             std::string* out_utf8,
                             std::string* out_error) {
  if (bytes.empty()) {
    *out_utf8 = "";
    return true;
  }

  DWORD flags = report_errors ? MB_ERR_INVALID_CHARS : 0;
  int wide_len = ::MultiByteToWideChar(
      code_page, flags, reinterpret_cast<const char*>(bytes.data()),
      static_cast<int>(bytes.size()), nullptr, 0);

  if (wide_len == 0 && flags != 0 &&
      ::GetLastError() == ERROR_INVALID_FLAGS) {
    flags = 0;
    wide_len = ::MultiByteToWideChar(
        code_page, flags, reinterpret_cast<const char*>(bytes.data()),
        static_cast<int>(bytes.size()), nullptr, 0);
  }

  if (wide_len <= 0) {
    *out_error = "Failed to decode bytes with Windows code page";
    return false;
  }

  std::wstring wide(static_cast<size_t>(wide_len), L'\0');
  int written = ::MultiByteToWideChar(
      code_page, flags, reinterpret_cast<const char*>(bytes.data()),
      static_cast<int>(bytes.size()), wide.data(), wide_len);
  if (written <= 0) {
    *out_error = "Failed during MultiByteToWideChar conversion";
    return false;
  }

  *out_utf8 = WideToUtf8(wide);
  return true;
}

bool EncodeTextWithCodePage(const std::string& utf8,
                            UINT code_page,
                            bool report_errors,
                            std::vector<uint8_t>* out_bytes,
                            std::string* out_error) {
  if (utf8.empty()) {
    out_bytes->clear();
    return true;
  }

  std::wstring wide = Utf8ToWide(utf8);
  if (wide.empty()) {
    *out_error = "Invalid UTF-8 input";
    return false;
  }

  DWORD flags = 0;
  BOOL used_default = FALSE;
  BOOL* used_default_ptr = nullptr;
  if (report_errors) {
    if (code_page == CP_UTF8 || code_page == 54936) {
      flags = WC_ERR_INVALID_CHARS;
    } else {
      used_default_ptr = &used_default;
    }
  }

  int byte_len = ::WideCharToMultiByte(
      code_page, flags, wide.data(), static_cast<int>(wide.size()), nullptr, 0,
      nullptr, used_default_ptr);
  if (byte_len <= 0 || (used_default_ptr != nullptr && used_default)) {
    *out_error = "Failed to encode text with Windows code page";
    return false;
  }

  out_bytes->resize(static_cast<size_t>(byte_len));
  int written = ::WideCharToMultiByte(
      code_page, flags, wide.data(), static_cast<int>(wide.size()),
      reinterpret_cast<char*>(out_bytes->data()), byte_len, nullptr,
      used_default_ptr);
  if (written <= 0 || (used_default_ptr != nullptr && used_default)) {
    *out_error = "Failed during WideCharToMultiByte conversion";
    return false;
  }

  return true;
}

std::optional<std::string> ShowOpenFileDialog(HWND owner) {
  IFileOpenDialog* dialog = nullptr;
  HRESULT hr = ::CoCreateInstance(CLSID_FileOpenDialog, nullptr,
                                  CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&dialog));
  if (FAILED(hr) || !dialog) return std::nullopt;

  DWORD options = 0;
  dialog->GetOptions(&options);
  dialog->SetOptions(options | FOS_FORCEFILESYSTEM | FOS_FILEMUSTEXIST);

  COMDLG_FILTERSPEC filters[] = {
      {L"\u6587\u672C\u6587\u4EF6 (*.txt;*.log;*.md;*.csv;*.json;*.lrc;*.srt)",
       L"*.txt;*.log;*.md;*.csv;*.json;*.lrc;*.srt"},
      {L"\u6240\u6709\u6587\u4EF6 (*.*)", L"*.*"},
  };
  dialog->SetFileTypes(2, filters);
  dialog->SetTitle(L"\u6253\u5F00\u6587\u672C\u6587\u4EF6");

  std::optional<std::string> selected_path;
  hr = dialog->Show(owner);
  if (SUCCEEDED(hr)) {
    IShellItem* item = nullptr;
    if (SUCCEEDED(dialog->GetResult(&item)) && item) {
      PWSTR file_path = nullptr;
      if (SUCCEEDED(item->GetDisplayName(SIGDN_FILESYSPATH, &file_path)) &&
          file_path) {
        selected_path = WideToUtf8(std::wstring(file_path));
        ::CoTaskMemFree(file_path);
      }
      item->Release();
    }
  }

  dialog->Release();
  return selected_path;
}

std::optional<std::string> ShowSaveFileDialog(
    HWND owner,
    const std::string& suggested_name) {
  IFileSaveDialog* dialog = nullptr;
  HRESULT hr = ::CoCreateInstance(CLSID_FileSaveDialog, nullptr,
                                  CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&dialog));
  if (FAILED(hr) || !dialog) return std::nullopt;

  DWORD options = 0;
  dialog->GetOptions(&options);
  dialog->SetOptions(options | FOS_FORCEFILESYSTEM | FOS_OVERWRITEPROMPT |
                     FOS_PATHMUSTEXIST);

  COMDLG_FILTERSPEC filters[] = {
      {L"\u6587\u672C\u6587\u6863 (*.txt)", L"*.txt"},
      {L"\u6240\u6709\u6587\u4EF6 (*.*)", L"*.*"},
  };
  dialog->SetFileTypes(2, filters);
  dialog->SetDefaultExtension(L"txt");
  dialog->SetTitle(L"\u53E6\u5B58\u4E3A");

  std::wstring wide_name = Utf8ToWide(suggested_name);
  if (!wide_name.empty()) {
    dialog->SetFileName(wide_name.c_str());
  }

  std::optional<std::string> selected_path;
  hr = dialog->Show(owner);
  if (SUCCEEDED(hr)) {
    IShellItem* item = nullptr;
    if (SUCCEEDED(dialog->GetResult(&item)) && item) {
      PWSTR file_path = nullptr;
      if (SUCCEEDED(item->GetDisplayName(SIGDN_FILESYSPATH, &file_path)) &&
          file_path) {
        selected_path = WideToUtf8(std::wstring(file_path));
        ::CoTaskMemFree(file_path);
      }
      item->Release();
    }
  }

  dialog->Release();
  return selected_path;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  RegisterPlatformChannels();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  ::DragAcceptFiles(GetHandle(), TRUE);

  HWND hwnd = GetHandle();
  if (hwnd != nullptr) {
    UINT corner_pref = DWMWCP_ROUND;
    ::DwmSetWindowAttribute(hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &corner_pref,
                            sizeof(corner_pref));
    MARGINS margins = {0, 0, 1, 0};
    ::DwmExtendFrameIntoClientArea(hwnd, &margins);
    ::SetWindowPos(hwnd, nullptr, 0, 0, 0, 0,
                   SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER |
                       SWP_NOOWNERZORDER);
    last_maximized_ = ::IsZoomed(hwnd) != FALSE;
  }

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  close_intercept_enabled_ = false;
  event_sink_.reset();
  if (event_channel_) {
    event_channel_->SetStreamHandler(nullptr);
    event_channel_.reset();
  }
  if (method_channel_) {
    method_channel_->SetMethodCallHandler(nullptr);
    method_channel_.reset();
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::RegisterPlatformChannels() {
  auto* messenger = flutter_controller_->engine()->messenger();
  const auto& codec = flutter::StandardMethodCodec::GetInstance();

  method_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          messenger, kMethodChannelName, &codec);

  method_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        HandleMethodCall(call, std::move(result));
      });

  event_channel_ =
      std::make_unique<flutter::EventChannel<flutter::EncodableValue>>(
          messenger, kIntentChannelName, &codec);

  auto handler = std::make_unique<
      flutter::StreamHandlerFunctions<flutter::EncodableValue>>(
      [this](const flutter::EncodableValue* /*arguments*/,
             std::unique_ptr<flutter::EventSink<flutter::EncodableValue>>&&
                 events)
          -> std::unique_ptr<
              flutter::StreamHandlerError<flutter::EncodableValue>> {
        event_sink_ = std::move(events);
        return nullptr;
      },
      [this](const flutter::EncodableValue* /*arguments*/)
          -> std::unique_ptr<
              flutter::StreamHandlerError<flutter::EncodableValue>> {
        event_sink_.reset();
        return nullptr;
      });

  event_channel_->SetStreamHandler(std::move(handler));
}

void FlutterWindow::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto& method = call.method_name();

  if (method == "pickOpenFile") {
    auto path = ShowOpenFileDialog(GetHandle());
    if (path.has_value()) {
      result->Success(flutter::EncodableValue(*path));
    } else {
      result->Success();
    }
    return;
  }

  if (method == "pickSaveFile") {
    std::string suggested_name = "untitled.txt";
    if (const auto* args =
            std::get_if<flutter::EncodableMap>(call.arguments())) {
      auto it = args->find(flutter::EncodableValue("suggestedName"));
      if (it != args->end()) {
        if (const auto* val = std::get_if<std::string>(&it->second)) {
          suggested_name = *val;
        }
      }
    }
    auto path = ShowSaveFileDialog(GetHandle(), suggested_name);
    if (path.has_value()) {
      result->Success(flutter::EncodableValue(*path));
    } else {
      result->Success();
    }
    return;
  }

  if (method == "decodeBytes") {
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (!args) {
      result->Error("INVALID_ARGS", "Missing arguments");
      return;
    }
    std::vector<uint8_t> bytes;
    std::string charset = "UTF-8";
    bool report_errors = false;

    if (auto it = args->find(flutter::EncodableValue("bytes"));
        it != args->end()) {
      if (const auto* vec = std::get_if<std::vector<uint8_t>>(&it->second)) {
        bytes = *vec;
      }
    }
    if (auto it = args->find(flutter::EncodableValue("charset"));
        it != args->end()) {
      if (const auto* val = std::get_if<std::string>(&it->second)) {
        charset = *val;
      }
    }
    if (auto it = args->find(flutter::EncodableValue("reportErrors"));
        it != args->end()) {
      if (const auto* val = std::get_if<bool>(&it->second)) {
        report_errors = *val;
      }
    }

    std::string decoded;
    std::string err;
    UINT cp = ResolveWindowsCodePage(charset);
    if (DecodeBytesWithCodePage(bytes, cp, report_errors, &decoded, &err)) {
      result->Success(flutter::EncodableValue(decoded));
    } else {
      result->Error("DECODE_ERROR", err);
    }
    return;
  }

  if (method == "encodeText") {
    const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
    if (!args) {
      result->Error("INVALID_ARGS", "Missing arguments");
      return;
    }
    std::string text;
    std::string charset = "UTF-8";
    bool report_errors = false;

    if (auto it = args->find(flutter::EncodableValue("text"));
        it != args->end()) {
      if (const auto* val = std::get_if<std::string>(&it->second)) {
        text = *val;
      }
    }
    if (auto it = args->find(flutter::EncodableValue("charset"));
        it != args->end()) {
      if (const auto* val = std::get_if<std::string>(&it->second)) {
        charset = *val;
      }
    }
    if (auto it = args->find(flutter::EncodableValue("reportErrors"));
        it != args->end()) {
      if (const auto* val = std::get_if<bool>(&it->second)) {
        report_errors = *val;
      }
    }

    std::vector<uint8_t> encoded;
    std::string err;
    UINT cp = ResolveWindowsCodePage(charset);
    if (EncodeTextWithCodePage(text, cp, report_errors, &encoded, &err)) {
      result->Success(flutter::EncodableValue(encoded));
    } else {
      result->Error("ENCODE_ERROR", err);
    }
    return;
  }

  if (method == "revealInExplorer") {
    std::string path;
    if (const auto* args =
            std::get_if<flutter::EncodableMap>(call.arguments())) {
      if (auto it = args->find(flutter::EncodableValue("path"));
          it != args->end()) {
        if (const auto* val = std::get_if<std::string>(&it->second)) {
          path = *val;
        }
      }
    }
    result->Success(flutter::EncodableValue(RevealPathInExplorer(path)));
    return;
  }

  if (method == "consumePendingDrop") {
    if (pending_dropped_path_.has_value()) {
      std::string path = *pending_dropped_path_;
      pending_dropped_path_.reset();
      result->Success(flutter::EncodableValue(path));
    } else {
      result->Success();
    }
    return;
  }

  if (method == "windowStartDrag") {
    HWND hwnd = GetHandle();
    if (hwnd != nullptr) {
      ::ReleaseCapture();
      ::SendMessageW(hwnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
    }
    result->Success(flutter::EncodableValue(true));
    return;
  }

  if (method == "windowStartResizeTop") {
    HWND hwnd = GetHandle();
    if (hwnd != nullptr && ::IsZoomed(hwnd) == FALSE) {
      ::ReleaseCapture();
      ::SendMessageW(hwnd, WM_SYSCOMMAND, SC_SIZE | WMSZ_TOP, 0);
    }
    result->Success(flutter::EncodableValue(true));
    return;
  }

  if (method == "windowStartResizeTopLeft") {
    HWND hwnd = GetHandle();
    if (hwnd != nullptr && ::IsZoomed(hwnd) == FALSE) {
      ::ReleaseCapture();
      ::SendMessageW(hwnd, WM_SYSCOMMAND, SC_SIZE | WMSZ_TOPLEFT, 0);
    }
    result->Success(flutter::EncodableValue(true));
    return;
  }

  if (method == "windowStartResizeTopRight") {
    HWND hwnd = GetHandle();
    if (hwnd != nullptr && ::IsZoomed(hwnd) == FALSE) {
      ::ReleaseCapture();
      ::SendMessageW(hwnd, WM_SYSCOMMAND, SC_SIZE | WMSZ_TOPRIGHT, 0);
    }
    result->Success(flutter::EncodableValue(true));
    return;
  }

  if (method == "setWindowCloseIntercept") {
    bool enabled = false;
    if (const auto* args =
            std::get_if<flutter::EncodableMap>(call.arguments())) {
      if (auto it = args->find(flutter::EncodableValue("enabled"));
          it != args->end()) {
        if (const auto* val = std::get_if<bool>(&it->second)) {
          enabled = *val;
        }
      }
    }
    close_intercept_enabled_ = enabled;
    result->Success(flutter::EncodableValue(true));
    return;
  }

  if (method == "windowMinimize") {
    HWND hwnd = GetHandle();
    if (hwnd != nullptr) {
      ::ShowWindow(hwnd, SW_MINIMIZE);
    }
    result->Success(flutter::EncodableValue(true));
    return;
  }

  if (method == "windowToggleMaximize") {
    HWND hwnd = GetHandle();
    bool now_max = false;
    if (hwnd != nullptr) {
      bool was_max = ::IsZoomed(hwnd) != FALSE;
      ::ShowWindow(hwnd, was_max ? SW_RESTORE : SW_MAXIMIZE);
      now_max = ::IsZoomed(hwnd) != FALSE;
    }
    result->Success(flutter::EncodableValue(now_max));
    return;
  }

  if (method == "windowIsMaximized") {
    HWND hwnd = GetHandle();
    result->Success(flutter::EncodableValue(hwnd != nullptr &&
                                            ::IsZoomed(hwnd) != FALSE));
    return;
  }

  if (method == "windowClose") {
    HWND hwnd = GetHandle();
    if (hwnd != nullptr) {
      allow_close_ = true;
      ::PostMessageW(hwnd, WM_CLOSE, 0, 0);
    }
    result->Success(flutter::EncodableValue(true));
    return;
  }

  result->NotImplemented();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_CLOSE) {
    if (close_intercept_enabled_ && !allow_close_ && method_channel_) {
      method_channel_->InvokeMethod("onWindowCloseRequested", nullptr);
      return 0;
    }
  }

  if (message == WM_NCCALCSIZE && wparam == TRUE && lparam != 0) {
    auto* params = reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam);
    const int cx_frame = GetSystemMetricForWindow(hwnd, SM_CXFRAME);
    const int cy_frame = GetSystemMetricForWindow(hwnd, SM_CYFRAME);
    const int padded = GetSystemMetricForWindow(hwnd, SM_CXPADDEDBORDER);
    const int inset_x = cx_frame + padded;
    const int inset_y = cy_frame + padded;
    params->rgrc[0].left += inset_x;
    params->rgrc[0].right -= inset_x;
    params->rgrc[0].bottom -= inset_y;
    if (::IsZoomed(hwnd) != FALSE) {
      params->rgrc[0].top += inset_y;
    }
    return 0;
  }

  if (message == WM_SIZE && method_channel_) {
    const bool is_max = ::IsZoomed(hwnd) != FALSE;
    if (is_max != last_maximized_) {
      last_maximized_ = is_max;
      method_channel_->InvokeMethod(
          "onWindowMaximizedChanged",
          std::make_unique<flutter::EncodableValue>(is_max));
    }
  }

  if (message == WM_GETMINMAXINFO && lparam != 0) {
    auto* mmi = reinterpret_cast<MINMAXINFO*>(lparam);
    const UINT dpi = FlutterDesktopGetDpiForMonitor(
        ::MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST));
    const double scale = dpi > 0 ? (dpi / 96.0) : 1.0;
    mmi->ptMinTrackSize.x = static_cast<LONG>(720 * scale);
    mmi->ptMinTrackSize.y = static_cast<LONG>(480 * scale);
    return 0;
  }

  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
    case WM_DROPFILES: {
      HDROP drop = reinterpret_cast<HDROP>(wparam);
      UINT length = ::DragQueryFileW(drop, 0, nullptr, 0);
      if (length > 0) {
        std::wstring wide_path(static_cast<size_t>(length) + 1, L'\0');
        if (::DragQueryFileW(drop, 0, wide_path.data(), length + 1) > 0) {
          wide_path.resize(length);
          std::string utf8_path = WideToUtf8(wide_path);
          if (event_sink_) {
            flutter::EncodableMap payload;
            payload[flutter::EncodableValue("kind")] =
                flutter::EncodableValue("dropped_file");
            payload[flutter::EncodableValue("path")] =
                flutter::EncodableValue(utf8_path);
            event_sink_->Success(flutter::EncodableValue(payload));
          } else {
            pending_dropped_path_ = utf8_path;
          }
        }
      }
      ::DragFinish(drop);
      return 0;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
