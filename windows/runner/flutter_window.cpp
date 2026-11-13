#include "flutter_window.h"

#include <optional>
#include <windows.h>
#include <winspool.h>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"

namespace {
std::string WideToUtf8(const std::wstring& value) {
  if (value.empty()) return {};
  const int size = WideCharToMultiByte(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), nullptr, 0, nullptr, nullptr);
  std::string result(size, '\0');
  WideCharToMultiByte(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), result.data(), size, nullptr, nullptr);
  return result;
}

std::wstring Utf8ToWide(const std::string& value) {
  if (value.empty()) return {};
  const int size = MultiByteToWideChar(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), nullptr, 0);
  std::wstring result(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, value.data(), static_cast<int>(value.size()), result.data(), size);
  return result;
}
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  printer_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "powergym/printer",
      &flutter::StandardMethodCodec::GetInstance());
  printer_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "defaultPrinter") {
          DWORD size = 0;
          GetDefaultPrinterW(nullptr, &size);
          std::wstring name(size, L'\0');
          if (size == 0 || !GetDefaultPrinterW(name.data(), &size)) {
            result->Success(flutter::EncodableValue());
            return;
          }
          name.resize(size > 0 ? size - 1 : 0);
          result->Success(flutter::EncodableValue(WideToUtf8(name)));
          return;
        }
        if (call.method_name() == "printers") {
          DWORD needed = 0, count = 0;
          EnumPrintersW(PRINTER_ENUM_LOCAL | PRINTER_ENUM_CONNECTIONS, nullptr, 2, nullptr, 0, &needed, &count);
          std::vector<BYTE> buffer(needed);
          if (needed == 0 || !EnumPrintersW(PRINTER_ENUM_LOCAL | PRINTER_ENUM_CONNECTIONS, nullptr, 2, buffer.data(), needed, &needed, &count)) {
            result->Success(flutter::EncodableList());
            return;
          }
          auto* printers = reinterpret_cast<PRINTER_INFO_2W*>(buffer.data());
          flutter::EncodableList names;
          for (DWORD i = 0; i < count; ++i) {
            if (printers[i].pPrinterName) names.emplace_back(WideToUtf8(printers[i].pPrinterName));
          }
          result->Success(flutter::EncodableValue(names));
          return;
        }
        if (call.method_name() == "printPdf") {
          const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
          if (!args) { result->Success(flutter::EncodableValue(false)); return; }
          auto bytesIt = args->find(flutter::EncodableValue("bytes"));
          if (bytesIt == args->end()) { result->Success(flutter::EncodableValue(false)); return; }
          const auto* bytes = std::get_if<flutter::EncodableValue::ByteList>(&bytesIt->second);
          std::wstring printerName;
          auto printerIt = args->find(flutter::EncodableValue("printer"));
          if (printerIt != args->end()) {
            if (const auto* value = std::get_if<std::string>(&printerIt->second)) printerName = Utf8ToWide(*value);
          }
          if (printerName.empty()) {
            DWORD size = 0; GetDefaultPrinterW(nullptr, &size);
            printerName.resize(size);
            if (size == 0 || !GetDefaultPrinterW(printerName.data(), &size)) { result->Success(flutter::EncodableValue(false)); return; }
            printerName.resize(size - 1);
          }
          if (bytes == nullptr || bytes->empty()) { result->Success(flutter::EncodableValue(false)); return; }
          HANDLE handle = nullptr;
          if (!OpenPrinterW(printerName.data(), &handle, nullptr)) { result->Success(flutter::EncodableValue(false)); return; }
          DOC_INFO_1W info{const_cast<LPWSTR>(L"Power Gym Visit Receipt"), nullptr, const_cast<LPWSTR>(L"RAW")};
          const BOOL started = StartDocPrinterW(handle, 1, reinterpret_cast<LPBYTE>(&info));
          const BOOL page = started && StartPagePrinter(handle);
          DWORD written = 0;
          const BOOL sent = page && WritePrinter(handle, const_cast<BYTE*>(bytes->data()), static_cast<DWORD>(bytes->size()), &written);
          if (page) EndPagePrinter(handle);
          if (started) EndDocPrinter(handle);
          ClosePrinter(handle);
          result->Success(flutter::EncodableValue(sent && written == bytes->size()));
          return;
        }
        result->NotImplemented();
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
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
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
