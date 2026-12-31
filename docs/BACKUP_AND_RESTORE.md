# Sao lưu và khôi phục ViFarm trên Windows

Quy trình này dành cho lần dọn workspace trước khi clone lại. Các đường dẫn máy dưới đây mô tả bố trí của máy ViFarm hiện tại. Trên máy khác, điều chỉnh thư mục theo vai trò và xác minh quyền trước khi sử dụng.

## 1. Kiểm tra phiên bản trước khi dọn

Thư mục nguồn `C:\Users\kaito\Downloads\Vifarm_App-master\Vifarm_App-master` có thể là bản giải nén không có `.git`. Bản clone host `C:\Users\kaito\Downloads\ViFarm_Git` mới cung cấp branch, lịch sử và các remote đã fetch. `git status` sạch trong bản clone không xác nhận bản giải nén đã được đồng bộ.

```powershell
$vifarmGit = 'C:\Users\kaito\Downloads\ViFarm_Git'
git -C $vifarmGit status --short --branch --untracked-files=all
git -C $vifarmGit fetch --prune origin
git -C $vifarmGit branch -vv
git ls-remote https://github.com/Trug-Kin/TikTokCloneProject.git refs/heads/integration/vifarm-final
gh pr view 31 --repo 2212426-create/Vifarm_App --json state,mergedAt,headRefName,headRefOid,baseRefName
```

Nếu PR còn mở, xác minh SHA của `integration/vifarm-final` trên fork. Nếu đã merge, fetch `master` nhóm và xem commit merge hoặc diff của PR để xác định cây làm việc. Khi dùng squash merge, hash commit cá nhân có thể khác hash trên `master` nhóm. Nếu bản giải nén có chỉnh sửa, so sánh từng nhóm file với checkout sạch. Lưu riêng khác biệt nghiệp vụ, ghi chú và fixture, sau đó chỉ áp dụng những thay đổi đã rà soát.

Giữ commit hoặc patch cục bộ chưa có trên remote. Nếu cần giữ lịch sử và các refs, chạy `git bundle create X:\ViFarm-Backup\ViFarm-Git.bundle --all` trong clone đã kiểm tra. Kiểm tra bundle bằng `git bundle verify` trong một Git repository. Bundle chỉ chứa object Git và có thể chứa bí mật lịch sử. Lưu bundle trong vùng sao lưu riêng.

## 2. Danh mục cần giữ

| Thành phần | Vị trí hiện tại hoặc nơi lấy | Vị trí khi khôi phục |
| --- | --- | --- |
| Flutter, Admin, Backend, Rules, lockfile, launcher, mã RecSys và worker | Cây commit của GitHub. Flutter có `pubspec.lock`, Node có `package-lock.json`. Firebase client hiện hành và Rules mẫu nằm trong repo. | Clone sạch theo [README](../README.md). Giữ thư mục Git riêng với bản trích xuất backup. |
| Source chỉ có ở bản giải nén và tài liệu đồ án | Thư mục workspace `.git`-free và những tệp báo cáo/slide minh chứng chỉ giữ local. | Giải nén vào thư mục đối chiếu; chuyển riêng các thay đổi đã kiểm tra sang clone nếu cần. |
| Biến môi trường Node/Admin, Dart define JSON, cấu hình host | `services/application-api/.env*`, `apps/admin-web/.env*`, `apps/mobile-flutter/env.json` hoặc file define local nếu có. Máy hiện tại còn có cấu hình trong `D:\ViFarm-Environments\config`, chứng thư trong `D:\ViFarm-Environments\certs` và bản sao cấu hình Admin dưới thư mục môi trường. | Đặt `.env`/`.env.local` đúng component hoặc giữ trong kho cấu hình ngoài repo. Cập nhật đường dẫn tuyệt đối và origin sau clone. Khôi phục khóa/chứng thư riêng trong kho được cấp quyền. |
| Firebase ADC và quyền máy chủ | ADC mặc định `%APPDATA%\gcloud\application_default_credentials.json`. Service account, nếu đang dùng, nằm tại đường dẫn `GOOGLE_APPLICATION_CREDENTIALS`. | Xác thực ADC lại bằng identity đã được cấp quyền. Lấy service account từ nơi quản lý bí mật đã duyệt nếu cần. Tránh sao chép toàn bộ hồ sơ gcloud, token phiên và hồ sơ trình duyệt. |
| Giấy tờ gian hàng | Từ API xác định provider. Khi dùng provider `local`, thư mục mặc định của host là `%USERPROFILE%\ViFarmPrivateStorage`. Khi dùng bucket riêng, `VIFARM_STORE_DOCUMENT_BUCKET` xác định bucket. | Locally giữ nguyên cây đối tượng `store_verification/...` với DACL khóa. Dữ liệu bucket vẫn nằm trong cloud, khôi phục quyền truy cập đúng môi trường. |
| Firebase/Cloudinary data | Auth, Firestore, RTDB, bucket và Cloudinary tài khoản hiện hành. Export cũ nếu đã có có thể nằm ở `data/firebase_export`, `firebase/backups` hoặc thư mục ngoài repo. | Clone không tải hoặc nhập các dữ liệu này. Dùng công cụ backup của dịch vụ đã cấp quyền nếu cần quy trình khôi phục dữ liệu. Tách export khỏi thư mục Git. |
| Chữ ký Android | Debug keystore thường nằm dưới `%USERPROFILE%\.android`; vị trí upload/release keystore do người quản lý bản phát hành nắm, có thể được tham chiếu bởi `apps/mobile-flutter/android/key.properties`. | Giữ upload/release key và mật khẩu riêng. Debug key có thể tạo lại, nhưng nếu chứng thư đổi phải đăng ký SHA mới với đúng Firebase Android app khi dùng Google Sign-In. |
| RecSys | Tương tác local có thể ở `%LOCALAPPDATA%\ViFarm\recsys\interactions.csv`. Export đặt theo `RECSYS_EXPORT_DIR`. Dataset và checkpoint thực nghiệm có thể nằm ngoài source. | Đặt dữ liệu thử/được phép vào thư mục ngoài Git. Tái tạo venv và khôi phục các tài nguyên thí nghiệm theo [tài liệu RecSys](../services/recsys/README.md). |
| DINOv2 | `D:\ViFarm-Research\vf-data-006\models` ở máy hiện tại. Mã model khóa tại `facebookresearch_dinov2_7764ea0f912e53c92e82eb78a2a1631e92725fc8`. | Khôi phục mã model và `checkpoints\dinov2_vits14_pretrain.pth` cùng thư mục, trỏ `VF_MODEL_DIR`. Kiểm tra hash theo `services/video-fingerprint/config.py`. |
| Gallery, DB, feature cache và media thử | Runtime gốc chỉ định bằng `VF_RUNTIME_DIR` hoặc `-RuntimeDir`, có `coordinator.db` và `blobs`. Media và manifest có thể nằm ở các bộ Gallery/DEMO_LIVE đã được cấp. | Khôi phục một snapshot thống nhất, gồm dữ liệu SQLite và media/blob đúng manifest. Giữ Gallery gốc, cache tham chiếu đã tạo và cache theo job/version cần sử dụng lại. [Trạng thái nghiên cứu và worker](operations/web-local-services.md) |

Khi một DB SQLite đang được sử dụng, dùng cơ chế snapshot hoặc SQLite backup API ở chế độ chỉ đọc theo quyền được cấp. Kiểm tra định danh snapshot, tính toàn vẹn của DB và SHA-256 của blob. Sao chép tùy ý mỗi `coordinator.db` có thể bỏ qua dữ liệu nằm trong WAL hoặc tạo DB/cache lệch thời điểm.

## 3. Tạo và kiểm tra bản sao lưu ngoài repo

1. Chọn thư mục riêng trên volume ổn định, ngoài mọi workspace ViFarm. Ưu tiên volume được mã hóa. Dùng thư mục mới, tắt kế thừa ACL cho bản sao riêng tư và chỉ cấp tài khoản chủ sở hữu, SYSTEM và Administrators. Kiểm tra bằng `icacls` trước khi sao chép. Với lưu trữ rời, dùng BitLocker hoặc gói mã hóa có mật khẩu được lưu riêng. Script có sẵn tại `scripts/copy_vifarm_backup.ps1` và có thể chạy lại. Nó đọc `SHA256SUMS.txt`, lấy hai mục ngoài Temp từ nguồn xác định bằng tham số, giữ tệp đích đã đúng hash và dừng nếu tệp đích khác hash.
2. Tách phần Git và phần tài nguyên ngoài Git. Giữ cả manifest tệp và danh sách mục lỗi đọc hoặc bỏ qua. Chỉ lấy các file xác thực cần khôi phục và được phép giữ. Phiên đăng nhập cần xác thực lại từ công cụ gốc.
3. Ghi SHA-256 sau khi tạo gói, đọc lại gói để kiểm tất cả mục. Giải nén thử vào vùng riêng tư khác và so manifest các tệp quan trọng. Ghi nhận riêng các mục bị thiếu hoặc không đọc được.

```powershell
$vifarmBackup = 'X:\ViFarm-Backup'
Get-ChildItem -LiteralPath $vifarmBackup -File | Where-Object Name -ne 'SHA256SUMS.txt' |
  Get-FileHash -Algorithm SHA256 | Format-Table Hash,Path
```

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\copy_vifarm_backup.ps1 `
  -Destination $vifarmBackup `
  -Source "$env:TEMP\ViFarm-Backup-20261231" `
  -Workspace (Get-Location).Path `
  -AdminEnvBackup 'D:\ViFarm-Environments\admin-web.env.local.backup' `
  -AndroidDebugKeystore "$env:USERPROFILE\.android\debug.keystore"
```

Manifest hiện tại có hai mục checksum không nằm trong Temp. Chúng phải được lấy từ `D:\ViFarm-Environments\admin-web.env.local.backup` và `%USERPROFILE%\.android\debug.keystore`. Nếu một trong hai nguồn không tồn tại hoặc hash không khớp manifest, script dừng và không tạo tệp giả.

Script copy dùng chung chính sách SID trong `scripts/vifarm_backup_acl.ps1`. Thư mục gốc phải có DACL được bảo vệ, do tài khoản đang chạy sở hữu, và cấp FullControl cho đúng chủ sở hữu, SYSTEM và Administrators. Một ACE cấp quyền đọc trực tiếp cho nhóm khác vẫn có hiệu lực và có thể được kế thừa xuống các tệp. Nếu phát hiện ACE ngoài phạm vi, kiểm tra chính xác SID, loại quyền và ACL của các tệp trước khi sửa. Giữ owner, group, ba quyền FullControl và manifest gốc khi xử lý.

Nếu có `ViFarm-local-files.zip` do đợt kiểm kê tạo, `MANIFEST.json` trong ZIP chứa hash và dung lượng từng tệp. Các prefix trong gói xác định nơi thử giải nén trước khi khôi phục.

| Prefix | Đích khi phục hồi |
| --- | --- |
| `workspace/` | Thư mục so sánh riêng của bản giải nén gốc. Giữ bản này riêng để rà khác biệt với GitHub. |
| `environments-config/`, `environments-certs/` | Kho cấu hình hoặc chứng thư ngoài repo do người sở hữu quản lý. |
| `copyright-research/` | Gốc của bộ `vf-data-006`. `models/` là thư mục model, còn Gallery/runtime cần tìm riêng nếu thiếu. |
| `private-storage/` | Kho hồ sơ local được tạo đúng quyền hoặc thư mục staging riêng để kiểm tra. Một root trống là hợp lệ nếu kho nguồn đã xác minh rỗng. |
| `recsys-local/` | Kho log tương tác local được bảo vệ. Chỉ nạp nếu đây là dữ liệu được phép cho môi trường cần chạy. |

Kiểm tra ZIP trước khi dùng `Expand-Archive -LiteralPath` để giải nén vào thư mục riêng đã khóa ACL. Tệp ZIP không tự khôi phục Windows owner/DACL. Thiết lập lại quyền trên đích trước khi đưa dữ liệu riêng tư vào đó. Bản sao đặt ở `%TEMP%` cần được chuyển sang nơi lưu ổn định và so SHA-256 lại trước khi xóa nguồn.

## 4. Khôi phục kho hồ sơ và tài nguyên nghiên cứu

1. Chọn loại Private Storage đúng với môi trường. Trên host hiện hành, `scripts/firebase/configure_vifarm_private_storage.ps1` kiểm kho mục tiêu và identity. Chạy mặc định để xem trạng thái. `-Apply` trên tài khoản được chỉ định tạo kho khi chưa tồn tại, theo policy đúng chủ sở hữu và đúng quyền. Đối với kho đang có dữ liệu hoặc có DACL khác, đối chiếu trước với [hướng dẫn ACL](operations/OPERATIONS.md).
2. Đối với local, đưa các đối tượng cần thiết vào kho đã xác minh và kiểm hash/dung lượng. Đối chiếu metadata bằng quyền hợp lệ trong môi trường phát triển. Đối với bucket, kiểm tra bucket, Public Access Prevention, quyền truy cập và metadata trỏ tới đối tượng. `/ready` của API không thay cho bước kiểm đọc hồ sơ.
3. Kiểm tra DINOv2. `Get-FileHash -Algorithm SHA256` trên tệp `.pth` phải khớp baseline trong `services/video-fingerprint/config.py`. Bảo toàn revision mã model và venv tương thích.
4. Chạy kiểm kê chỉ đọc bằng `scripts/firebase/find_vifarm_worker_runtime_readonly.ps1` để tìm `coordinator.db` và blob của đúng Gallery. Nếu còn thiếu gốc, tìm từ bản lưu gốc của nhóm. Cache tham chiếu được xem như tài nguyên vận hành, khác với build cache.
5. Chạy preflight `scripts/ops/run_firebase_worker_target.ps1` với `-ModelDir` và `-RuntimeDir` theo [README](../README.md#8-recsys-và-copyright-worker), trước khi kết luận có thể xử lý video. Tránh bật xử lý hoặc thay đổi dữ liệu để kiểm khả năng khôi phục.

## 5. Kiểm thử trên clone độc lập

1. Tạo clone mới từ GitHub và xác minh SHA, nhánh, `git status`, README và lockfile.
2. Cài dependencies từ đầu theo README. Kiểm tra `flutter doctor`, chạy build Android Debug và Web, Admin typecheck/build, test Node và test RecSys. Dùng môi trường ảo mới để chứng minh dependency có thể tái tạo.
3. Dùng Emulator Suite và API QA riêng để thử khởi động, xác thực và truy cập UI. Kiểm API `/health` gồm `capabilities`, gọi `/ready`, thử Admin và Flutter trên origin đã cấu hình. Nếu cần xác minh USB, chạy cấu hình **ViFarm Android USB** trên đúng điện thoại với API đã kiểm.
4. Kiểm riêng quyền Private Storage, RecSys API và worker preflight trên dữ liệu hợp lệ. Chứng minh dependency phục hồi, process chạy, mô hình sẵn sàng và quyền dữ liệu là các phép kiểm khác nhau.
5. Xác minh có thể chỉnh source và xem `git diff` trong clone. Lưu báo cáo, hash của backup và những exception còn mở bên ngoài source.

## 6. Phạm vi dọn sau khi kiểm chứng

| Có thể tạo lại | Điều kiện trước khi xóa |
| --- | --- |
| `node_modules`, `.dart_tool`, `.gradle`, `build`, `dist`, cache Pub/npm, `__pycache__`, `.pytest_cache` | SDK và registry hoặc cache ngoại tuyến còn đủ để cài lại. Dừng các tiến trình đang sử dụng trước khi dọn. |
| Venv Python, SDK tải về trong `.tooling` | Có bản cài đúng phiên bản, wheel cần thiết hoặc snapshot đã kiểm thử. Tránh xóa bản SDK duy nhất khi máy chưa có mạng. |
| Log debug, output QA và profile trình duyệt tạm | Giữ những báo cáo và bằng chứng kiểm thử duy nhất cần dùng. Phiên trình duyệt có thể mất khi dọn. |
| Workspace cũ và clone cũ | Chỉ dọn khi mọi thay đổi đã được push hoặc backup, clone độc lập đã kiểm chứng và backup ổn định có thể đọc lại bằng tài khoản host. |

`SAFE_TO_DELETE` yêu cầu xác minh đủ cả mã nguồn mới nhất, tệp local chưa push, bản sao lưu ngoài dự án có thể đọc và khôi phục, cùng các thành phần vận hành cần thiết. Nếu còn thiếu Gallery, credential đã cấp hoặc bước nghiệm thu độc lập chưa chạy được, giữ workspace và các kho ngoài repo cho đến khi xác minh xong.

Sau khi kiểm chứng bản sao, `scripts/publish_vifarm_restore_docs.ps1` xác minh PR #31 và dùng bundle chỉ chứa tài liệu để xuất bản. Bundle này phục vụ cập nhật tài liệu. Giữ riêng `ViFarm-Source.bundle` để khôi phục toàn bộ source và lịch sử.
