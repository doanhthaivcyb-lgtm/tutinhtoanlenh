# Tự tính toán lệnh — Panel MT5

EA panel trên chart MT5: tự tính số lệnh vừa giới hạn lỗ, rồi đặt các lệnh chờ trong một vùng giá — thao tác trực tiếp trên panel, không cần vào Input sửa thông số giao dịch.

## File

- `TuTinhToanLenh.mq5` — EA duy nhất của tool. Trong Input chỉ còn Magic, vị trí và màu panel. Mọi thông số giao dịch đều sửa trên panel.

## Cài đặt

1. Copy `TuTinhToanLenh.mq5` vào thư mục `MQL5/Experts` của MT5.
2. Mở MetaEditor, mở file, biên dịch (F7). Sửa mọi lỗi biên dịch nếu có trước khi dùng.
3. Gắn EA lên chart XAUUSD (ví dụ `XAUUSD.vx` trên Valetax), bật **Algo Trading** trên MT5.
4. **Test trên tài khoản DEMO trước.** Code này được viết trong môi trường không có MetaEditor/MT5 thật nên chưa được biên dịch hay chạy thật. Đừng dùng tiền thật khi chưa tự biên dịch và test demo xong.

## Các mục trên panel

| Nhóm | Mục |
|---|---|
| Vùng vào lệnh | Nút **BUY / SELL**; Giá cao, Giá thấp (nhập trên panel hoặc kéo 2 đường đứt nét trên chart); Bước giá giữa các lệnh |
| Rủi ro | Lot cố định mỗi lệnh (nút Lot − / Lot +, hoặc gõ trực tiếp); SL chung (gõ trực tiếp, kéo đường SL đỏ, hoặc nút SL −1 / SL +1); Giới hạn lỗ tối đa, mặc định 1000 USD |
| Tự tính | Số lệnh tối đa, tổng lot, lỗ dự kiến nếu chạm SL, giá trung bình, danh sách các giá sẽ đặt, giá nào bị loại vì vượt giới hạn lỗ |
| Chốt lời | Nút bật/tắt TP, giá TP (gõ trực tiếp hoặc kéo đường TP xanh) |
| Nút thao tác | **Tính lại**, **Đặt lệnh**, **Hủy lệnh chờ** (chỉ lệnh của tool), **Đóng hết** (chỉ vị thế của tool), **Xóa vùng/đường** theo đường kéo trên chart |
| Sửa SL/TP lệnh đã mở | Ô **SL mới** và **TP mới** (nhập `0` = giữ nguyên phía đó), nút chọn phạm vi **Vị thế / Vị thế + Lệnh chờ**, nút **Áp dụng SL/TP**, và 2 dòng tính **Nếu chạm SL / Nếu chạm TP** cho các lệnh trong phạm vi |
| Trạng thái | Giá Bid/Ask và spread hiện tại; số vị thế đang mở và lãi/lỗ của riêng nhóm lệnh này, số lệnh chờ |
| Bảo vệ | Không đặt nếu tổng lỗ vượt giới hạn, SL sai hướng, TP sai hướng. Đặt thêm được khi đã có lệnh của tool; giá nào đã có lệnh chờ của tool ở cùng mức giá và cùng loại lệnh sẽ bị bỏ qua, chỉ đặt các giá mới. Muốn đặt lại đúng giá cũ thì hủy lệnh chờ đó trước. |
| Tiện ích | Preset nhanh: **0.1 lot / 1000 USD** và **0.3 lot / 1000 USD** |

Đường kéo trên chart: 2 đường đứt nét xanh là 2 đầu vùng giá, đường đỏ là SL, đường xanh lá là TP (chỉ hiện khi bật TP). Kéo đường xong panel tự tính lại.

## Cách tính số lệnh

1. Sinh các giá ứng viên trong vùng `[Giá thấp, Giá cao]` theo bước giá.
2. Tính lỗ từng giá nếu chạm SL: `lỗ = |SL − giá vào| / tick size × tick value × lot`. Với XAUUSD, 0.1 lot thì mỗi 1 USD tương đương 10 USD; 0.3 lot thì 30 USD.
3. Sắp xếp các giá theo lỗ tăng dần (giá gần SL nhất được ưu tiên), cộng dồn cho đến khi tổng lỗ vừa giới hạn. Giá còn lại bị loại.

## Ví dụ đã kiểm tra bằng tính tay

SELL 3781–3771, SL 3787, giới hạn lỗ 1000 USD:

- Lot 0.1 → **9 lệnh** tại 3781, 3780, 3779, 3778, 3777, 3776, 3775, 3774, 3773. Lỗ dự kiến **900 USD**. Lệnh tiếp theo ở 3772 sẽ đẩy tổng lên 1050 USD nên bị loại.
- Lot 0.3 → **4 lệnh** tại 3781, 3780, 3779, 3778. Lỗ dự kiến **900 USD**. Lệnh tiếp theo ở 3777 sẽ đẩy tổng lên 1200 USD nên bị loại.

Lưu ý: con số trên dùng tick value/size mà MT5 báo cho symbol. Nếu sàn báo tick value khác, EA tính theo số đó, và kết quả có thể khác tính tay. Luôn kiểm tra dòng “Lỗ dự kiến” trên panel trước khi bấm Đặt lệnh.

## Loại lệnh chờ được đặt

EA tự chọn theo giá hiện tại của từng mức giá: SELL thì trên giá thị trường là Sell Limit, dưới giá thị trường là Sell Stop; BUY thì ngược lại. SL/TP chung được gắn cho từng lệnh chờ. Nếu một mức giá quá gần giá thị trường (dưới mức stops level của sàn), lệnh đó có thể bị sàn từ chối và EA báo số lệnh lỗi trên panel.

## Thay đổi v1.03 — sửa SL/TP cho lệnh đã mở + tính lời/lãi nếu chạm SL/TP

Mục mới ở cuối panel, chỉ áp dụng cho lệnh mang Magic của tool trên đúng symbol đang mở chart:

- Nhập **SL mới** và/hoặc **TP mới**. Nhập `0` ở một phía nghĩa là giữ nguyên SL/TP cũ của từng lệnh ở phía đó; phải nhập ít nhất một phía khác 0 mới áp dụng được.
- Nút phạm vi chuyển giữa **Vị thế** (mặc định, chỉ các vị thế đang mở) và **Vị thế + Lệnh chờ**.
- Bấm **Áp dụng SL/TP**: cùng một mức SL/TP mới được ghi vào mọi lệnh trong phạm vi. Lệnh nào có SL/TP mới sai hướng so với giá vào của nó (ví dụ một mức SL chung không thể vừa đúng cho cả BUY lẫn SELL) sẽ bị bỏ qua và báo số lượng bỏ qua/lỗi trên panel, không sửa nửa vời lệnh đó.
- Hai dòng **Nếu chạm SL / Nếu chạm TP** tính tổng lời/lãi nếu tất cả lệnh hợp lệ trong phạm vi cùng chạm mức đó, dùng SL/TP mới nếu đã nhập, không thì dùng SL/TP hiện tại của từng lệnh. Với lệnh chờ, con số là giả định: lệnh khớp đúng giá đặt rồi mới chạm SL/TP. Lệnh bị bỏ qua vì sai hướng không tính vào tổng.
- Đổi SL/TP mới trên panel chỉ thay đổi con số tính toán; SL/TP thật của lệnh chỉ đổi khi bấm **Áp dụng SL/TP**.

## Thay đổi v1.02 — cho phép đặt thêm lệnh

Từ v1.02, bấm **Đặt lệnh** khi đã có lệnh của tool vẫn đặt thêm được. Các giá đã có lệnh chờ của tool ở cùng mức giá và cùng loại lệnh sẽ bị bỏ qua (báo “bỏ qua trùng”) và chỉ các giá mới được đặt. Lưu ý: giới hạn lỗ trong mỗi lần bấm được tính riêng cho đợt đặt đó, không cộng dồn với các lệnh đã đặt trước — tổng lỗ thật nếu tất cả cùng chạm SL có thể vượt giới hạn, nên tự kiểm tra tổng trước khi đặt thêm.

## Thay đổi v1.01 — sửa lỗi đặt trùng giá

Bản đầu đặt 9 lệnh nhưng cả 9 cùng một mức giá trên MT5 thật. Bản 1.01 đổi `PlaceOrders` sang: tính lại một lần rồi sao chép giá sang mảng cục bộ, chặn đặt nếu các giá tính ra trùng nhau hoặc vùng giá quá hẹp so với bước giá, gửi từng lệnh bằng `MqlTradeRequest` mới hoàn toàn, ghi log `TTL PLACE` cho từng giá và đọc lại số mức giá khác nhau thật sự sau khi đặt (hiện trên panel: “Giá khác nhau: X/9”).

Kiểm tra sau khi cập nhật: xóa/hủy hết lệnh cũ của tool, biên dịch lại, bấm **Tính lại** và xem dòng “Gia dat:” trên panel phải liệt kê các giá khác nhau (ví dụ 3781, 3780, …), rồi mới bấm **Đặt lệnh**. Sau đó mở tab Experts/Nhật ký, copy các dòng `TTL PLACE` và `TTL PLACED` nếu vẫn trùng giá — đó là bằng chứng để sửa tiếp, vì môi trường viết code không có MT5 thật để tái hiện lỗi này.

## Cảnh báo

- Đây là công cụ đặt lệnh, không phải tín hiệu hay bot tự giao dịch. Nó chỉ đặt đúng những gì hiển thị trên panel.
- Kiểm tra spread, stops level và đủ margin trước khi đặt. Lệnh chờ khớp thật có thể trượt giá và lỗ thực tế khác lỗ dự kiến.
- Mỗi nhóm lệnh mang một Magic riêng (mặc định `20261207`). Đừng dùng trùng Magic với bot khác trên cùng tài khoản/symbol.
