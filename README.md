# ViFarm

ViFarm là ứng dụng video ngắn và thương mại nông sản. Flutter phục vụ người mua và người bán trên Android và Web. Admin Web quản lý người dùng, gian hàng, sản phẩm, video và quảng cáo. API Node.js xử lý các nghiệp vụ cần xác thực và giao dịch phía máy chủ. RecSys và Copyright Worker chạy dưới dạng dịch vụ Python riêng.

Nếu chuẩn bị xóa bản làm việc, kiểm tra trước theo [Hướng dẫn sao lưu và khôi phục](docs/BACKUP_AND_RESTORE.md). Clone cung cấp phiên bản mã nguồn đã push. Dữ liệu production, giấy tờ riêng tư, phiên đăng nhập và các tài nguyên nghiên cứu được quản lý riêng.

## 1. Công cụ trên Windows

| Công cụ | Phiên bản và vai trò |
| --- | --- |
| Git for Windows | Dùng Git có hỗ trợ `git switch`, `git worktree` và HTTPS. GitHub CLI hữu ích khi xác minh PR và quyền push. |
| Flutter và Dart | Flutter **3.44.5 stable** đi kèm Dart **3.12.2**. `pubspec.yaml` yêu cầu Dart `^3.12.1`. Cài Flutter SDK ở ngoài thư mục clone và thêm `bin` vào `PATH`. |
| Android Studio | Cài plugin Flutter, Android SDK Platform 36, Platform-Tools, SDK Command-line Tools, Build-Tools và NDK `28.2.13676358` khi Android Gradle yêu cầu. Dùng Android Studio có hỗ trợ AGP 9.1.1. Wrapper của source dùng Gradle **9.3.1**, Kotlin **2.4.10**. Điện thoại cần API 24 trở lên. |
| Java | Dùng **JDK 21** cho Android Gradle và đặt Gradle JDK trong Android Studio. Firebase CLI mới có thể yêu cầu JDK 25 cho emulator. Dùng mức CLI yêu cầu hoặc giữ phiên bản CLI đã kiểm thử. |
| Node.js và npm | Mốc Windows đã kiểm thử **Node 24.21.0**, npm **11.19.0**. Dùng `npm.cmd` trong PowerShell để tránh vướng execution policy của `npm.ps1`. |
| Python | Mốc Windows dùng **Python 3.15.0 x64** với các môi trường ảo hiện có. Khi cài mới, chọn Python x64 có wheel tương thích cho cả PyTorch và OpenCV. Kiểm tra resolver trước khi chốt phiên bản cho máy mới. Tạo môi trường ảo riêng cho hai dịch vụ. |
| Trình duyệt và VS Code | Chrome hoặc Edge cho Web. Trong VS Code cài Flutter và Dart, TypeScript đã có sẵn, cài thêm Python nếu chỉnh các dịch vụ nghiên cứu. |
| Firebase CLI và FFmpeg | `firebase-tools` phục vụ emulator. FFmpeg/ffprobe chỉ cần khi chạy luồng nghiên cứu có gọi các binary này hoặc xử lý media cục bộ. Worker dùng OpenCV để giải mã. Flutter, Admin và API không phụ thuộc FFmpeg để khởi động. |

Cài từ trang phát hành chính thức của từng công cụ. Kiểm tra các lệnh sau trong PowerShell mới.

```powershell
git --version
flutter --version
flutter doctor -v
node --version
npm.cmd --version
python --version
java -version
```

Nếu dùng Android, chạy `flutter doctor --android-licenses`. Nếu cần emulator Firebase, kiểm tra `firebase.cmd --version`. Có thể cài CLI bằng `npm.cmd install --global firebase-tools` hoặc cài phiên bản đã được nhóm kiểm thử. `ffmpeg -version` và `ffprobe -version` hữu ích khi thiết lập nghiên cứu media.

## 2. Lấy mã nguồn và mở dự án

```powershell
git clone https://github.com/2212426-create/Vifarm_App.git ViFarm
Set-Location .\ViFarm
git fetch --prune origin
git status --short --branch
git log -1 --oneline
```

Dùng `master` của nhóm sau khi PR tích hợp đã merge. Để tiếp tục từ nhánh tích hợp khi PR còn mở, lấy đúng nhánh từ repository cá nhân.

```powershell
git remote add personal https://github.com/Trug-Kin/TikTokCloneProject.git
git fetch personal refs/heads/integration/vifarm-final:refs/remotes/personal/integration/vifarm-final
git switch --track personal/integration/vifarm-final
```

Nếu remote `personal` đã có, kiểm tra bằng `git remote get-url personal` và chỉ chạy lại các lệnh fetch/switch cần thiết. Mở gốc repo bằng `code .` hoặc **File → Open Folder** trong VS Code. Chọn Python interpreter của từng dịch vụ khi chỉnh phần Python. Mở `apps/mobile-flutter` trong Android Studio để thấy các cấu hình Run của Flutter.

| Thư mục | Nội dung |
| --- | --- |
| `apps/mobile-flutter` | Ứng dụng Flutter hiện hành. Entrypoint `lib/main.dart`, khai báo gói `pubspec.yaml`, khóa phiên bản `pubspec.lock`, cấu hình `.run` cho Android/Web. |
| `apps/admin-web` | React/TypeScript/Vite, bắt đầu từ `src`. `package-lock.json` dùng với `npm ci`. |
| `services/application-api` | Node.js. `src/server.cjs` khởi động HTTP, `test` chứa các ca nghiệp vụ. |
| `firebase` | Rules Firestore, Storage, Realtime Database và indexes. `firebase.json` ở gốc chọn các tệp dùng với Firebase CLI. |
| `services/recsys` | FastAPI, gợi ý video và pipeline thực nghiệm. `docs` và `results` lưu phương pháp, mốc kiểm chứng và kết quả. |
| `services/video-fingerprint` | Adapter, worker bản quyền và bộ đối chiếu video. Mã nguồn nằm trong Git. Model, video nguồn và cache được phục hồi riêng. |
| `scripts`, `docs`, `test-fixtures` | Launcher, hướng dẫn vận hành, kiểm thử và dữ liệu mẫu. `archive/mobile-android` là ứng dụng native lịch sử. |

## 3. Cài dependencies

Chạy từ gốc repository. `flutter pub get --enforce-lockfile` và `npm ci` giúp phát hiện lockfile lệch.

```powershell
npm.cmd --prefix services/application-api ci
npm.cmd --prefix apps/admin-web ci
Push-Location .\apps\mobile-flutter
flutter pub get --enforce-lockfile
Pop-Location
python -m venv .tooling\recsys-venv
& .\.tooling\recsys-venv\Scripts\python.exe -m pip install -r .\services\recsys\requirements.txt
python -m venv .tooling\research-venv
& .\.tooling\research-venv\Scripts\python.exe -m pip install -r .\services\video-fingerprint\requirements.txt pytest
```

Hai `requirements.txt` khai báo khoảng phiên bản. Nếu cần tái lập chính xác, dùng danh sách gói đã lưu từ môi trường làm việc và cài các wheel tương ứng cho đúng Python/CPU hoặc CUDA. Không copy nguyên venv sang đường dẫn khác để thay bước cài.

## 4. Firebase, Cloudinary và cấu hình máy chủ

### Môi trường phát triển cô lập

`firebase.json` dùng các cổng Auth `9097`, Firestore `8187`, RTDB `9007`, Storage `9197`. Mở hai PowerShell tại gốc repo. Chỉ chạy khi các cổng emulator còn trống và shell không mang credential production.

```powershell
# Cửa sổ 1
powershell.exe -NoProfile -File .\scripts\qa\run_vifarm_qa.ps1 -Action Emulators
```

```powershell
# Cửa sổ 2, tạo dữ liệu mẫu chỉ trong project demo-vifarm-recovery
powershell.exe -NoProfile -File .\scripts\qa\run_vifarm_qa.ps1 -Action Api
```

Sau khi API QA báo sẵn sàng, cửa sổ thứ ba có thể đọc URL từ `.tooling/qa-environment/runtime.json`. Launcher QA chọn cổng API riêng. Bộ fixture cô lập là cơ sở để tập phát triển và kiểm thử. [Hướng dẫn QA và triển khai](docs/operations/OPERATIONS.md)

### Project Firebase đã được cấp quyền

| Cấu hình | Cách khôi phục |
| --- | --- |
| Authentication | Dùng đúng project. Bật hoặc xác nhận provider Email/Password và Google theo môi trường được giao. Authorized Domains phải khớp origin Web. Khi dùng Android Google Sign-In, đăng ký đúng package name và SHA của chứng thư ký Debug/Release tương ứng. Đăng nhập lại sau clone. |
| Flutter Firebase | Kiểm tra `apps/mobile-flutter/lib/firebase_options.dart` và `apps/mobile-flutter/android/app/google-services.json`. Các tệp client đã có cho project hiện hành. Nếu dùng project khác, tạo cấu hình client đúng project bằng FlutterFire CLI hoặc Firebase Console. Giữ các file nền tảng đồng nhất. |
| Firestore và RTDB | Kiểm tra project ID, URL database và Rules/indexes được `firebase.json` trỏ tới. Firestore giữ dữ liệu ứng dụng, RTDB phục vụ các luồng như chat và thông báo. Clone không đồng bộ dữ liệu hoặc phiên bản Rules đã công bố. Kiểm thử Rules với emulator trước khi giao người có quyền đánh giá. |
| Storage | Dùng bucket và quyền của môi trường đã được duyệt. Bucket hồ sơ riêng tư là cấu hình riêng với media công khai. Xem phần Private Storage bên dưới. |
| Cloudinary | Khôi phục cloud name và unsigned upload preset dành đúng tài nguyên ảnh/video. Flutter đọc `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_UPLOAD_PRESET`, `CLOUDINARY_IMAGE_UPLOAD_PRESET` và `CLOUDINARY_VIDEO_UPLOAD_PRESET` qua Dart define. Admin dùng các biến `VITE_CLOUDINARY_*` tương ứng trong `.env.local`. API secret của Cloudinary chỉ lưu ở nơi quản lý bí mật phía máy chủ. |
| Firebase Admin | Dùng Google Cloud Workload Identity của môi trường triển khai nếu có, hoặc ADC của tài khoản được cấp quyền. Với Google Cloud CLI, xác thực ADC bằng `gcloud auth application-default login` trên host. Nếu phải dùng tệp service account được cấp, để ngoài repo và trỏ `GOOGLE_APPLICATION_CREDENTIALS` tới tệp đó. |

> Cấu hình client Firebase và biến `VITE_` được đóng gói vào ứng dụng. Giữ khóa Gemini, service account, token, signing key và dữ liệu người dùng ở ngoài Git và ngoài client.

## 5. Backend API và Private Storage

Để chạy thủ công trên project Firebase được giao, sao chép `.env.example`, chỉnh `.env` cục bộ rồi nạp file bằng Node. `npm start` gọi `src/server.cjs` và chỉ đọc biến đã có trong process. Mặc định outbox được bật khi thiếu biến tương ứng, do đó khai báo rõ `VIFARM_OUTBOX_ENABLED=false` cho phiên phát triển.

```powershell
Push-Location .\services\application-api
if (!(Test-Path -LiteralPath .env)) { Copy-Item .env.example .env }
# Sửa GCLOUD_PROJECT, FIREBASE_DATABASE_URL, HOST, PORT và ALLOWED_ORIGINS trong .env
$env:VIFARM_OUTBOX_ENABLED = 'false'
node --env-file=.env src/server.cjs
Pop-Location
```

`ALLOWED_ORIGINS` chứa các origin đầy đủ, gồm scheme, host và port của Flutter Web/Admin. API mặc định lắng nghe `127.0.0.1:8081`. Kiểm tra từ cửa sổ khác.

```powershell
$vifarmHealth = Invoke-RestMethod 'http://127.0.0.1:8081/health'
$vifarmHealth.capabilities
Invoke-RestMethod 'http://127.0.0.1:8081/ready'
```

`/health` cho biết tiến trình, identity và các contract trong trường `capabilities`. `/ready` kiểm tra các phụ thuộc chính. Kiểm tra riêng quyền lưu/đọc hồ sơ nếu thử một lần khôi phục Private Storage.

- **Kho tệp local đã cấp quyền:** khôi phục nguyên cây đường dẫn đối tượng từ bản sao lưu vào một thư mục ngoài repository. Kiểm tra DACL bằng script cấu hình và bảo toàn tên tệp tương ứng `store_verification/...`. Dùng `VIFARM_PRIVATE_STORAGE_PROVIDER=local` và `VIFARM_LOCAL_PRIVATE_STORAGE_DIR` hoặc chạy launcher bên dưới.
- **Kho bucket riêng:** đặt `VIFARM_STORE_DOCUMENT_BUCKET` tới bucket đã duyệt. Tài khoản chạy API cần quyền phù hợp, và bucket cần Public Access Prevention ở trạng thái `enforced`. Các tài liệu không dùng Cloudinary hoặc URL công khai. [API đăng ký gian hàng](services/application-api/README.md#private-store-registration-and-review)

Launcher dành cho cấu hình Windows host của ViFarm dùng ADC đúng project và với lựa chọn `local` thì kiểm tra quyền kho trước khi khởi động. Chỉ dùng sau khi kiểm tra không có phiên API cần giữ trên cổng đó.

```powershell
powershell.exe -NoProfile -File .\scripts\firebase\configure_vifarm_private_storage.ps1
powershell.exe -NoProfile -File .\scripts\ops\start_vifarm_host.ps1 -ApiOnly -PrivateStorageProvider local -LocalPrivateStorageDir "$env:USERPROFILE\ViFarmPrivateStorage"
```

`configure_vifarm_private_storage.ps1` mặc định kiểm tra. Xem [yêu cầu ACL và thao tác khôi phục](docs/BACKUP_AND_RESTORE.md#4-khôi-phục-kho-hồ-sơ-và-tài-nguyên-nghiên-cứu) trước khi yêu cầu tạo hoặc khôi phục kho.

## 6. Flutter Web và Android

Chạy Web Debug với API host đã cấu hình.

```powershell
Push-Location .\apps\mobile-flutter
flutter run -d chrome --target lib/main.dart --web-port 8082 --dart-define=VIFARM_API_URL=http://127.0.0.1:8081 --dart-define=ALLOW_LOCAL_API=true
Pop-Location
```

Chạy Web Debug cô lập với API QA đã khởi động ở phần 4.

```powershell
$vifarmQa = Get-Content -Raw .\.tooling\qa-environment\runtime.json | ConvertFrom-Json
Push-Location .\apps\mobile-flutter
flutter run -d chrome --target lib/main.dart --web-port 8082 --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=ALLOW_LOCAL_API=true "--dart-define=VIFARM_API_URL=$($vifarmQa.apiBase)"
Pop-Location
```

Flutter chỉ bật Firebase Emulator trong chế độ Debug. Dùng `--dart-define-from-file` với file JSON local khi có nhiều cấu hình cần khôi phục. `.env.example` của Flutter liệt kê biến Cloudinary, còn source thực tế nhận các giá trị qua Dart define.

Trên Android thật, mở `apps/mobile-flutter` bằng Android Studio, chọn Flutter SDK, bật USB debugging và chấp nhận khóa RSA trên máy thật. Kiểm tra trên host.

```powershell
$vifarmAdb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $vifarmAdb devices -l
powershell.exe -NoProfile -File .\scripts\ops\prepare_android_usb.ps1 -DeviceId '<SERIAL_USB>'
```

Đổi `<SERIAL_USB>` thành serial điện thoại. Chọn cấu hình **ViFarm Android USB** rồi nhấn Run. Script kiểm trạng thái API và thiết lập `adb reverse tcp:8081 tcp:8081` nếu cần. Cấu hình dùng `config/local-android-usb.json` và URL `http://127.0.0.1:8081`. `10.0.2.2` dành cho Android Emulator. Bản Release dùng URL HTTPS thực tế. [Hướng dẫn USB](docs/operations/OPERATIONS.md)

## 7. Admin Web

```powershell
Push-Location .\apps\admin-web
if (!(Test-Path -LiteralPath .env.local)) { Copy-Item .env.example .env.local }
# Điền cấu hình Firebase Web, API và Cloudinary của môi trường đã chọn
npm.cmd run dev -- --host 127.0.0.1
Pop-Location
```

Mở `http://127.0.0.1:3000` và đăng nhập bằng tài khoản nhân sự có quyền trong Firebase và dữ liệu phân quyền của ViFarm. Với môi trường QA đã chạy, dùng `powershell.exe -NoProfile -File .\scripts\qa\run_vifarm_qa.ps1 -Action Admin` từ gốc repo để nạp cấu hình demo. Vite chỉ nối emulator ở chế độ dev. Chạy build là kiểm tra biên dịch, không phải kiểm thử đăng nhập, bucket hay môi trường mạng.

## 8. RecSys và Copyright Worker

### RecSys API

Trên host ViFarm đã có ADC và môi trường ảo, chạy từ gốc repo, khai báo chính xác origin Web đang sử dụng.

```powershell
powershell.exe -NoProfile -File .\scripts\ops\start_vifarm_recsys.ps1 -AllowedOrigins 'http://localhost:8082,http://127.0.0.1:3000'
Invoke-RestMethod 'http://127.0.0.1:8000/health'
```

Launcher dùng project ViFarm, Firebase Auth, dữ liệu live và bind loopback. Với project riêng hoặc dữ liệu thử đã được cấp, chạy `python -m uvicorn src.api.app:app --host 127.0.0.1 --port 8000` từ `services/recsys` bằng Python của venv. Đặt `TOPTOP_FIREBASE_PROJECT`, `TOPTOP_RTDB_URL`, `RECSYS_AUTH_MODE=firebase`, `RECSYS_ALLOWED_ORIGINS` và chọn `RECSYS_DATA_SOURCE=live` hoặc `export` với `RECSYS_EXPORT_DIR` phù hợp. Chế độ `off` chỉ dành cho fixture local. Khi kiểm tra UI, xác minh URL gợi ý app đang dùng và trường `model_used`, `is_cold_start`, `fallback_reason`. `/health` có phản hồi chưa đủ để chứng minh mô hình gợi ý cá nhân hóa đang phục vụ. [Tài liệu RecSys](services/recsys/README.md)

### Copyright Worker

Khôi phục môi trường Python riêng, mã DINOv2 đúng revision, checkpoint `checkpoints/dinov2_vits14_pretrain.pth`, `coordinator.db` và các blob đặc trưng của đúng Gallery. Giữ thư mục runtime ngoài Git và đặt `VF_MODEL_DIR`, `VF_DATASET_DIR` hoặc `VF_RUNTIME_DIR` theo mục đích. Không thay thế cache Gallery bằng một thư mục mới rỗng.

```powershell
$vifarmModel = 'D:\ViFarm-Research\vf-data-006\models'
$vifarmRuntime = '<đường dẫn runtime đầy đủ đã khôi phục>'
powershell.exe -NoProfile -File .\scripts\ops\run_firebase_worker_target.ps1 -ModelDir $vifarmModel -RuntimeDir $vifarmRuntime
```

Lệnh trên là preflight đọc. Dùng đúng runtime có DB, cache và nguồn đã kiểm tra checksum. Chế độ xử lý request hoặc worker thường trực cần được phép riêng theo môi trường. Các checkpoint và dataset thực nghiệm RecSys cũng cần khôi phục riêng nếu chạy lại nghiên cứu. [Danh mục khôi phục](docs/BACKUP_AND_RESTORE.md)

## 9. Kiểm thử, build và xử lý lỗi

```powershell
npm.cmd --prefix services/application-api test
npm.cmd --prefix apps/admin-web run lint
npm.cmd --prefix apps/admin-web run build
Push-Location .\apps\mobile-flutter
dart analyze
flutter test
flutter build web --release
# Build debug khi cần kiểm tra toolchain Android, không cài lên điện thoại
flutter build apk --debug
Pop-Location
Push-Location .\services\recsys
& ..\..\.tooling\recsys-venv\Scripts\python.exe -m pytest tests/test_api.py tests/test_local_serving_transport.py
python docs/check_docs.py
Pop-Location
```

| Hiện tượng | Kiểm tra |
| --- | --- |
| Checkout báo chưa cấu hình địa chỉ dịch vụ | Kiểm tra Dart define `VIFARM_API_URL`, `/health`, `/ready`, `ALLOW_LOCAL_API` và ADB reverse nếu dùng USB. Sau khi đổi define, khởi chạy lại tiến trình Flutter. |
| CORS hoặc đăng nhập Google lỗi | So chính xác scheme/host/port trong `ALLOWED_ORIGINS` và authorized domains. Kiểm tra project ID, API key client và SHA Android với đúng phiên bản đang chạy. |
| Giấy tờ riêng tư lỗi | Kiểm tra provider, ACL của kho local hoặc metadata/IAM của bucket riêng, sau đó so đối tượng cần đọc theo `store_verification/...`. |
| Emulator lỗi Java hoặc trùng cổng | Xem yêu cầu JDK từ Firebase CLI. Kiểm tra cổng đang nghe và xác định chủ tiến trình trước khi dừng hoặc chuyển môi trường. |
| Worker báo `REFERENCE_CACHE_REQUIRED` | Kiểm tra database, Gallery và từng blob trong đúng snapshot. Mã nguồn và checkpoint chỉ khôi phục được một phần runtime. |
| RecSys dùng Popularity | Đọc readiness, chế độ dữ liệu, `model_used` và `fallback_reason`. Kết quả nghiên cứu offline và dữ liệu phục vụ trực tuyến có dữ liệu đầu vào riêng. |

## 10. Tiếp tục phát triển và push

```powershell
git switch -c feat/ten-thay-doi
git status --short
git diff
git add -- README.md
git diff --cached --check
git diff --cached --stat
git commit -m 'Mo ta thay doi'
git push -u personal HEAD
```

Dùng `origin` thay cho `personal` khi `origin` là fork bạn có quyền push. Kiểm tra vùng staged để giữ `.env`, keystore, export, runtime và bản sao lưu ngoài commit. [Quy trình kiểm tra trước khi xóa workspace](docs/BACKUP_AND_RESTORE.md)

## 11. Kiến trúc và tài liệu vận hành

- Hệ thống gồm Flutter/Riverpod, Admin React/TypeScript, API Node.js, RecSys FastAPI và Copyright Worker. Ứng dụng kết nối Firebase cho dữ liệu và xác thực, Cloudinary cho media công khai và API Node.js cho các nghiệp vụ máy chủ.
- Thư mục `scripts/ops` chứa launcher và công cụ Android. `scripts/qa` chứa công cụ kiểm thử. `scripts/firebase` chứa công cụ quản lý Firebase. `services/video-fingerprint/benchmarks` và `results` lưu phần thực nghiệm và kết quả riêng của worker.
- Link chia sẻ video dùng `https://hubertphung.github.io/vifarm-share-page/?id=<videoId>` và mở Flutter qua `vifarm://open/video/<videoId>`.
- [Kiến trúc Firebase](docs/architecture/FIREBASE_ARCHITECTURE.md), [luồng khiếu nại bản quyền](docs/architecture/COPYRIGHT_APPEAL_FLOW.md), [vận hành](docs/operations/OPERATIONS.md) và [quy trình demo](docs/operations/DEMO_RUNBOOK.md).
- Giấy phép [MIT](LICENSE).
