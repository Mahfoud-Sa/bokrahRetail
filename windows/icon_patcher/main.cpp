#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>

#include <cstdint>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

namespace {

constexpr WORD kAppIconGroupId = 101;  // Matches IDI_APP_ICON in runner/resource.h
constexpr WORD kDefaultLangId = MAKELANGID(LANG_ENGLISH, SUBLANG_ENGLISH_US);
constexpr DWORD kDefaultWaitTimeoutMs = 10000;

#pragma pack(push, 1)
struct IconDirHeader {
  uint16_t reserved;
  uint16_t type;
  uint16_t count;
};

struct IconDirEntry {
  uint8_t width;
  uint8_t height;
  uint8_t color_count;
  uint8_t reserved;
  uint16_t planes;
  uint16_t bit_count;
  uint32_t bytes_in_res;
  uint32_t image_offset;
};

struct GrpIconDirEntry {
  uint8_t width;
  uint8_t height;
  uint8_t color_count;
  uint8_t reserved;
  uint16_t planes;
  uint16_t bit_count;
  uint32_t bytes_in_res;
  uint16_t id;
};
#pragma pack(pop)

struct ParsedIconFrame {
  IconDirEntry entry;
  std::vector<uint8_t> data;
};

struct ResourceRecord {
  LPWSTR type;
  WORD id;
  WORD lang;
};

struct Options {
  DWORD parent_pid = 0;
  std::wstring exe_path;
  std::wstring ico_path;
  std::wstring app_ico_path;
  std::wstring status_path;
  bool no_relaunch = false;
  DWORD timeout_ms = kDefaultWaitTimeoutMs;
};

std::string WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) return {};
  int size = WideCharToMultiByte(CP_UTF8, 0, wide.c_str(),
                                 static_cast<int>(wide.size()), nullptr, 0,
                                 nullptr, nullptr);
  if (size <= 0) return {};
  std::string out(static_cast<size_t>(size), '\0');
  WideCharToMultiByte(CP_UTF8, 0, wide.c_str(), static_cast<int>(wide.size()),
                      out.data(), size, nullptr, nullptr);
  return out;
}

std::string EscapeJson(const std::string& input) {
  std::string out;
  out.reserve(input.size() + 8);
  for (char c : input) {
    switch (c) {
      case '"':
        out += "\\\"";
        break;
      case '\\':
        out += "\\\\";
        break;
      case '\n':
        out += "\\n";
        break;
      case '\r':
        out += "\\r";
        break;
      default:
        out.push_back(c);
        break;
    }
  }
  return out;
}

void WriteStatusFile(const std::wstring& status_path,
                     bool success,
                     const std::string& code,
                     const std::string& message) {
  if (status_path.empty()) return;
  std::ofstream file(status_path.c_str(), std::ios::binary | std::ios::trunc);
  if (!file.is_open()) return;
  file << "{\"success\":" << (success ? "true" : "false")
       << ",\"code\":\"" << EscapeJson(code) << "\""
       << ",\"message\":\"" << EscapeJson(message) << "\"}";
  file.flush();
}

bool ParseArgs(Options* opts, std::string* error) {
  int argc = 0;
  LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
  if (!argv) {
    *error = "Failed to parse command line arguments.";
    return false;
  }

  for (int i = 1; i < argc; ++i) {
    std::wstring arg = argv[i];
    if (arg == L"--no-relaunch") {
      opts->no_relaunch = true;
    } else if (arg == L"--pid" && i + 1 < argc) {
      opts->parent_pid = static_cast<DWORD>(_wtol(argv[++i]));
    } else if (arg == L"--exe" && i + 1 < argc) {
      opts->exe_path = argv[++i];
    } else if (arg == L"--ico" && i + 1 < argc) {
      opts->ico_path = argv[++i];
    } else if (arg == L"--app-ico" && i + 1 < argc) {
      opts->app_ico_path = argv[++i];
    } else if (arg == L"--status" && i + 1 < argc) {
      opts->status_path = argv[++i];
    } else if (arg == L"--timeout-ms" && i + 1 < argc) {
      long val = _wtol(argv[++i]);
      if (val > 0) opts->timeout_ms = static_cast<DWORD>(val);
    }
  }

  LocalFree(argv);

  if (opts->exe_path.empty() || opts->ico_path.empty()) {
    *error = "Missing required --exe or --ico arguments.";
    return false;
  }
  return true;
}

void WaitForParentProcess(DWORD pid, DWORD timeout_ms) {
  if (pid == 0) return;
  HANDLE hProcess = OpenProcess(SYNCHRONIZE, FALSE, pid);
  if (!hProcess) return;
  WaitForSingleObject(hProcess, timeout_ms);
  CloseHandle(hProcess);
}

bool ParseIcoFile(const std::wstring& ico_path,
                  std::vector<ParsedIconFrame>* frames,
                  std::string* error) {
  std::ifstream file(ico_path.c_str(), std::ios::binary | std::ios::ate);
  if (!file.is_open()) {
    *error = "Unable to open icon file: " + WideToUtf8(ico_path);
    return false;
  }

  const std::streamsize file_size = file.tellg();
  if (file_size < static_cast<std::streamsize>(sizeof(IconDirHeader))) {
    *error = "Icon file is too small to contain an ICO header.";
    return false;
  }

  std::vector<uint8_t> bytes(static_cast<size_t>(file_size));
  file.seekg(0, std::ios::beg);
  if (!file.read(reinterpret_cast<char*>(bytes.data()), file_size)) {
    *error = "Failed to read icon file contents.";
    return false;
  }

  IconDirHeader header{};
  std::memcpy(&header, bytes.data(), sizeof(IconDirHeader));
  if (header.reserved != 0 || header.type != 1 || header.count == 0) {
    *error = "Invalid ICO file header.";
    return false;
  }

  const size_t dir_end =
      sizeof(IconDirHeader) +
      static_cast<size_t>(header.count) * sizeof(IconDirEntry);
  if (bytes.size() < dir_end) {
    *error = "ICO directory entries exceed file size.";
    return false;
  }

  frames->clear();
  frames->reserve(header.count);
  for (uint16_t i = 0; i < header.count; ++i) {
    IconDirEntry entry{};
    const size_t entry_offset =
        sizeof(IconDirHeader) + static_cast<size_t>(i) * sizeof(IconDirEntry);
    std::memcpy(&entry, bytes.data() + entry_offset, sizeof(IconDirEntry));

    const uint64_t end_offset =
        static_cast<uint64_t>(entry.image_offset) + entry.bytes_in_res;
    if (entry.bytes_in_res == 0 || end_offset > bytes.size()) {
      *error = "ICO image entry out of bounds.";
      return false;
    }

    ParsedIconFrame frame;
    frame.entry = entry;
    frame.data.assign(bytes.begin() + entry.image_offset,
                      bytes.begin() + static_cast<size_t>(end_offset));
    frames->push_back(std::move(frame));
  }

  return true;
}

struct EnumContext {
  LPWSTR current_type;
  WORD current_id;
  std::vector<ResourceRecord>* records;
};

BOOL CALLBACK EnumLangProc(HMODULE /*hModule*/,
                           LPCWSTR /*lpType*/,
                           LPCWSTR /*lpName*/,
                           WORD wLanguage,
                           LONG_PTR lParam) {
  auto* ctx = reinterpret_cast<EnumContext*>(lParam);
  ctx->records->push_back({ctx->current_type, ctx->current_id, wLanguage});
  return TRUE;
}

BOOL CALLBACK EnumNameProc(HMODULE hModule,
                           LPCWSTR lpType,
                           LPWSTR lpName,
                           LONG_PTR lParam) {
  if (!IS_INTRESOURCE(lpName)) return TRUE;
  auto* ctx = reinterpret_cast<EnumContext*>(lParam);
  WORD id = static_cast<WORD>(reinterpret_cast<ULONG_PTR>(lpName));
  if (lpType == RT_GROUP_ICON && id != kAppIconGroupId) {
    return TRUE;
  }
  ctx->current_id = id;
  EnumResourceLanguagesW(hModule, lpType, lpName, EnumLangProc, lParam);
  return TRUE;
}

void CollectExistingIconResources(const std::wstring& exe_path,
                                  std::vector<ResourceRecord>* records) {
  HMODULE hMod = LoadLibraryExW(exe_path.c_str(), nullptr,
                                LOAD_LIBRARY_AS_DATAFILE |
                                    LOAD_LIBRARY_AS_IMAGE_RESOURCE);
  if (!hMod) return;

  EnumContext ctx{RT_ICON, 0, records};
  EnumResourceNamesW(hMod, RT_ICON, EnumNameProc,
                     reinterpret_cast<LONG_PTR>(&ctx));

  ctx.current_type = RT_GROUP_ICON;
  EnumResourceNamesW(hMod, RT_GROUP_ICON, EnumNameProc,
                     reinterpret_cast<LONG_PTR>(&ctx));

  FreeLibrary(hMod);
}

bool PatchExecutableIcon(const std::wstring& exe_path,
                         const std::vector<ParsedIconFrame>& frames,
                         std::string* error) {
  std::vector<ResourceRecord> existing_records;
  CollectExistingIconResources(exe_path, &existing_records);

  const std::wstring backup_path = exe_path + L".bak";
  if (!CopyFileW(exe_path.c_str(), backup_path.c_str(), FALSE)) {
    *error = "Failed to create executable backup before patching (error " +
             std::to_string(GetLastError()) + ").";
    return false;
  }

  HANDLE hUpdate = nullptr;
  for (int attempt = 0; attempt < 10; ++attempt) {
    hUpdate = BeginUpdateResourceW(exe_path.c_str(), FALSE);
    if (hUpdate) break;
    Sleep(250);
  }

  if (!hUpdate) {
    DeleteFileW(backup_path.c_str());
    *error = "BeginUpdateResource failed (error " +
             std::to_string(GetLastError()) + ").";
    return false;
  }

  bool ok = true;

  // Remove previous RT_ICON and IDI_APP_ICON RT_GROUP_ICON entries.
  for (const auto& rec : existing_records) {
    UpdateResourceW(hUpdate, rec.type, MAKEINTRESOURCEW(rec.id), rec.lang,
                    nullptr, 0);
  }

  // Build RT_GROUP_ICON payload and write each RT_ICON frame.
  std::vector<uint8_t> group_data(
      sizeof(IconDirHeader) + frames.size() * sizeof(GrpIconDirEntry));
  IconDirHeader group_header{0, 1, static_cast<uint16_t>(frames.size())};
  std::memcpy(group_data.data(), &group_header, sizeof(IconDirHeader));

  for (size_t i = 0; i < frames.size(); ++i) {
    const WORD icon_id = static_cast<WORD>(i + 1);
    const auto& frame = frames[i];

    if (!UpdateResourceW(hUpdate, RT_ICON, MAKEINTRESOURCEW(icon_id),
                         kDefaultLangId,
                         const_cast<uint8_t*>(frame.data.data()),
                         static_cast<DWORD>(frame.data.size()))) {
      *error = "UpdateResource failed for RT_ICON #" +
               std::to_string(icon_id) + " (error " +
               std::to_string(GetLastError()) + ").";
      ok = false;
      break;
    }

    GrpIconDirEntry grp_entry{};
    grp_entry.width = frame.entry.width;
    grp_entry.height = frame.entry.height;
    grp_entry.color_count = frame.entry.color_count;
    grp_entry.reserved = frame.entry.reserved;
    grp_entry.planes = frame.entry.planes == 0 ? 1 : frame.entry.planes;
    grp_entry.bit_count =
        frame.entry.bit_count == 0 ? 32 : frame.entry.bit_count;
    grp_entry.bytes_in_res = frame.entry.bytes_in_res;
    grp_entry.id = icon_id;

    const size_t offset = sizeof(IconDirHeader) + i * sizeof(GrpIconDirEntry);
    std::memcpy(group_data.data() + offset, &grp_entry,
                sizeof(GrpIconDirEntry));
  }

  if (ok) {
    if (!UpdateResourceW(hUpdate, RT_GROUP_ICON,
                         MAKEINTRESOURCEW(kAppIconGroupId), kDefaultLangId,
                         group_data.data(),
                         static_cast<DWORD>(group_data.size()))) {
      *error = "UpdateResource failed for RT_GROUP_ICON (error " +
               std::to_string(GetLastError()) + ").";
      ok = false;
    }
  }

  if (!EndUpdateResourceW(hUpdate, !ok)) {
    if (ok) {
      *error = "EndUpdateResource failed (error " +
               std::to_string(GetLastError()) + ").";
      ok = false;
    }
  }

  if (!ok) {
    // Restore original executable from backup.
    CopyFileW(backup_path.c_str(), exe_path.c_str(), FALSE);
    DeleteFileW(backup_path.c_str());
    return false;
  }

  DeleteFileW(backup_path.c_str());
  return true;
}

void RelaunchExecutable(const std::wstring& exe_path) {
  if (exe_path.empty()) return;
  STARTUPINFOW si{};
  si.cb = sizeof(si);
  PROCESS_INFORMATION pi{};
  std::wstring cmd = L"\"" + exe_path + L"\"";
  if (CreateProcessW(exe_path.c_str(), cmd.data(), nullptr, nullptr, FALSE,
                     DETACHED_PROCESS, nullptr, nullptr, &si, &pi)) {
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
  }
}

}  // namespace

int APIENTRY wWinMain(HINSTANCE /*hInstance*/,
                      HINSTANCE /*hPrevInstance*/,
                      LPWSTR /*lpCmdLine*/,
                      int /*nCmdShow*/) {
  Options opts;
  std::string error;

  if (!ParseArgs(&opts, &error)) {
    WriteStatusFile(opts.status_path, false, "invalid_args", error);
    return 1;
  }

  WaitForParentProcess(opts.parent_pid, opts.timeout_ms);

  std::vector<ParsedIconFrame> frames;
  if (!ParseIcoFile(opts.ico_path, &frames, &error)) {
    WriteStatusFile(opts.status_path, false, "invalid_ico", error);
    if (!opts.no_relaunch) RelaunchExecutable(opts.exe_path);
    return 2;
  }

  if (!PatchExecutableIcon(opts.exe_path, frames, &error)) {
    WriteStatusFile(opts.status_path, false, "patch_failed", error);
    if (!opts.no_relaunch) RelaunchExecutable(opts.exe_path);
    return 3;
  }

  // Also sync {app}\app_icon.ico when present (used by Inno Setup shortcuts).
  if (!opts.app_ico_path.empty()) {
    DWORD attrs = GetFileAttributesW(opts.app_ico_path.c_str());
    if (attrs != INVALID_FILE_ATTRIBUTES) {
      CopyFileW(opts.ico_path.c_str(), opts.app_ico_path.c_str(), FALSE);
    }
  }

  SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);

  WriteStatusFile(opts.status_path, true, "ok", "");

  if (!opts.no_relaunch) {
    RelaunchExecutable(opts.exe_path);
  }

  return 0;
}
