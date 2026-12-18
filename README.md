# Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều

> **Nhóm chuyên môn:** Bán lẻ, POS, Kho vận & Chuỗi cung ứng | **Kho độc lập:** `vbc-official/rtl-procure-to-pay-p2p-control` | **Giấy phép:** MIT

Thiết lập quy trình kiểm soát nội bộ từ Đề nghị mua hàng (PR), Đơn đặt hàng (PO), Phiếu nhập kho (GRN) đến Hóa đơn thanh toán (Invoice) theo nguyên tắc đối chiếu 3 chiều (3-Way Matching) chống gian lận và thanh toán nhầm.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Doanh nghiệp mở rộng quy mô, phát sinh tình trạng đặt hàng không qua duyệt, thanh toán trùng hóa đơn hoặc trả tiền cho lượng hàng thực tế không nhập đủ.
- Cần phân tách trách nhiệm (SoD) rõ ràng giữa người đề xuất mua, người đặt hàng, người nhận hàng tại kho và người duyệt chi thanh toán.
- Cần chuẩn hóa bộ chứng từ đầu vào hợp lệ để khấu trừ thuế GTGT và hạch toán chi phí được trừ khi quyết toán thuế TNDN.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `rtl-procure-to-pay-p2p-control` để thực hiện: Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Luật Kế toán 88/2015/QH13 và Thông tư 200/2014/TT-BTC (hoặc TT 133/2016/TT-BTC) về quy trình chứng từ nhập kho và thanh toán công nợ.
- Luật Thuế GTGT và Luật Thuế TNDN quy định điều kiện chứng từ thanh toán không dùng tiền mặt (đối với hóa đơn từ ngưỡng quy định theo luật hiện hành) và hóa đơn điện tử hợp lệ.
- Khung kiểm soát nội bộ COSO về phân tách nhiệm vụ (Segregation of Duties) trong chu trình Mua hàng - Trả tiền.

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Ma trận phân quyền duyệt chi** | Hạn mức phê duyệt Đề nghị mua hàng (PR) và Đơn đặt hàng (PO) theo từng cấp quản lý (Trưởng bộ phận, KTT, Giám đốc). |
| **Dữ liệu đơn hàng & Kho** | Đơn đặt hàng (PO) đã duyệt, Phiếu nhập kho thực tế (GRN) do thủ kho lập và Biên bản kiểm tra chất lượng (nếu có). |
| **Hóa đơn & Chứng từ NCC** | Hóa đơn điện tử (file XML/PDF) do nhà cung cấp phát hành, Phiếu giao hàng và Hợp đồng/Báo giá. |
| **Chính sách công nợ** | Điều khoản thanh toán (tạm ứng, trả ngay, công nợ Net 15/30/45 ngày) và thông tin tài khoản ngân hàng thụ hưởng của NCC. |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Ma trận phân quyền duyệt chi": "<Hạn mức phê duyệt Đề nghị mua hàng (PR) và Đơn đ>",
  "Dữ liệu đơn hàng & Kho": "<Đơn đặt hàng (PO) đã duyệt, Phiếu nhập kho thực >",
  "Hóa đơn & Chứng từ NCC": "<Hóa đơn điện tử (file XML/PDF) do nhà cung cấp p>",
  "Chính sách công nợ": "<Điều khoản thanh toán (tạm ứng, trả ngay, công n>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Khởi tạo và phê duyệt Đề nghị mua hàng (PR) - Đơn đặt hàng (PO)
  - Bộ phận có nhu cầu (hoặc hệ thống cảnh báo ROP) lập Đề nghị mua hàng (PR) nêu rõ SKU, số lượng, lý do và ngân sách.
  - Bộ phận Mua hàng chọn NCC theo bảng giá đã duyệt, phát hành Đơn đặt hàng (PO) chính thức và trình ký duyệt đúng hạn mức trước khi gửi NCC.

### Bước 2: Nhận hàng thực tế và lập Phiếu nhập kho (GRN) độc lập
  - Thủ kho đối chiếu hàng thực giao với PO (đếm số lượng thực tế, kiểm tra quy cách/hạn sử dụng, không tự ý nhận hàng vượt PO khi chưa có duyệt bổ sung).
  - Lập Phiếu nhập kho (GRN) ghi nhận đúng số lượng thực nhận đạt chuẩn; hàng lỗi/thiếu lập Biên bản giao nhận sai lệch có chữ ký tài xế NCC.

### Bước 3: Kiểm tra tính hợp lệ của Hóa đơn điện tử đầu vào
  - Kế toán kiểm tra file XML hóa đơn điện tử của NCC: tra cứu trạng thái hoạt động MST người bán, chữ ký số, tên/địa chỉ/MST công ty mình và nội dung hàng hóa.
  - Lưu trữ bản gốc XML và PDF hóa đơn vào hệ thống lưu trữ chứng từ kế toán.

### Bước 4: Thực hiện Đối chiếu 3 chiều (3-Way Matching)
  - Đối chiếu khớp hoàn toàn 3 chứng từ: [1] Đơn đặt hàng (PO: đơn giá, điều khoản) == [2] Phiếu nhập kho (GRN: số lượng thực nhận) == [3] Hóa đơn NCC (Invoice: số lượng, đơn giá, thành tiền, thuế suất).
  - Khóa thanh toán (Payment Hold) ngay lập tức nếu phát hiện bất kỳ sai lệch nào về giá hoặc số lượng vượt ngưỡng dung sai cho phép; yêu cầu điều chỉnh hóa đơn hoặc xuất hóa đơn bổ sung.

### Bước 5: Lập Đề nghị thanh toán và chi tiền đúng hạn
  - Kế toán công nợ tập hợp đủ bộ hồ sơ (PR/PO + GRN + Hóa đơn XML + Biên bản đối chiếu công nợ nếu trả theo đợt) trình Kế toán trưởng/Giám đốc duyệt chi.
  - Thực hiện chuyển khoản ngân hàng từ tài khoản công ty vào đúng tài khoản đã đăng ký của NCC (hoặc thanh toán theo quy định không dùng tiền mặt) và gạch nợ trên hệ thống.

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Nguyên tắc 3-Way Matching: Chỉ duyệt chi khi (Số lượng trên Hóa đơn <= Số lượng trên GRN <= Số lượng trên PO) VÀ (Đơn giá trên Hóa đơn == Đơn giá trên PO).
- Nguyên tắc Phân tách trách nhiệm (SoD): Người lập PO tuyệt đối không được kiêm nhiệm Thủ kho ký nhận GRN và không được kiêm nhiệm Kế toán duyệt lệnh chuyển tiền.
- Quy tắc Chống thanh toán trùng: Hệ thống kế toán phải kiểm tra trùng Số hóa đơn + Ký hiệu + MST người bán trước khi hạch toán công nợ.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Cho phép mua hàng bằng miệng/Zalo trước rồi mới làm PO hợp thức hóa sau khi hóa đơn đã về (PO After-the-fact), làm mất tác dụng kiểm soát ngân sách.
- [!] Kế toán chỉ đối chiếu PO với Hóa đơn (2-Way Matching) mà bỏ qua Phiếu nhập kho (GRN), dẫn đến trả tiền cho cả số hàng bị giao thiếu hoặc hư hỏng.
- [!] Thanh toán vào tài khoản cá nhân của nhân viên kinh doanh bên bán thay vì tài khoản công ty của NCC khiến chi phí không được khấu trừ thuế GTGT và bị loại khi quyết toán thuế.

### Checklist đầu ra bắt buộc
- [ ] Lưu đồ quy trình Procure-to-Pay (P2P) chuẩn kèm ma trận phân quyền duyệt chi (DOA).
- [ ] Bảng kiểm soát Đối chiếu 3 chiều (PO - GRN - Invoice) trước khi thanh toán.
- [ ] Checklist kiểm tra tính hợp pháp, hợp lệ của Hóa đơn điện tử đầu vào (file XML).
- [ ] Mẫu Biên bản giao nhận sai lệch (Shortage/Damage Report) khi nhập kho.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/rtl-procure-to-pay-p2p-control.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\rtl-procure-to-pay-p2p-control` (Windows) hoặc `~/.gemini/config/plugins/rtl-procure-to-pay-p2p-control` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/rtl-procure-to-pay-p2p-control/` vào `.agents/skills/rtl-procure-to-pay-p2p-control` hoặc `.claude/skills/rtl-procure-to-pay-p2p-control`.

### Cấu trúc tệp trong Repository
```text
rtl-procure-to-pay-p2p-control/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/rtl-procure-to-pay-p2p-control/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
