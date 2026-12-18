#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="214"
SKILL_SLUG="rtl-procure-to-pay-p2p-control"
REPO_URL="https://github.com/vbc-official/rtl-procure-to-pay-p2p-control.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Ma trận phân quyền duyệt chi" "Hạn mức phê duyệt Đề nghị mua hàng (PR) và Đơn đặt hàng (PO) theo từng cấp quản lý (Trưởng bộ phận, KTT, Giám đốc)."
  printf '  - %s: %s\n' "Dữ liệu đơn hàng & Kho" "Đơn đặt hàng (PO) đã duyệt, Phiếu nhập kho thực tế (GRN) do thủ kho lập và Biên bản kiểm tra chất lượng (nếu có)."
  printf '  - %s: %s\n' "Hóa đơn & Chứng từ NCC" "Hóa đơn điện tử (file XML/PDF) do nhà cung cấp phát hành, Phiếu giao hàng và Hợp đồng/Báo giá."
  printf '  - %s: %s\n' "Chính sách công nợ" "Điều khoản thanh toán (tạm ứng, trả ngay, công nợ Net 15/30/45 ngày) và thông tin tài khoản ngân hàng thụ hưởng của NCC."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Lưu đồ quy trình Procure-to-Pay (P2P) chuẩn kèm ma trận phân quyền duyệt chi (DOA)."
  printf '%s\n' "2. [ ] Bảng kiểm soát Đối chiếu 3 chiều (PO - GRN - Invoice) trước khi thanh toán."
  printf '%s\n' "3. [ ] Checklist kiểm tra tính hợp pháp, hợp lệ của Hóa đơn điện tử đầu vào (file XML)."
  printf '%s\n' "4. [ ] Mẫu Biên bản giao nhận sai lệch (Shortage/Damage Report) khi nhập kho."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Khởi tạo và phê duyệt Đề nghị mua hàng (PR) - Đơn đặt hàng (PO)"
  printf '   - %s\n' "Bộ phận có nhu cầu (hoặc hệ thống cảnh báo ROP) lập Đề nghị mua hàng (PR) nêu rõ SKU, số lượng, lý do và ngân sách."
  printf '   - %s\n' "Bộ phận Mua hàng chọn NCC theo bảng giá đã duyệt, phát hành Đơn đặt hàng (PO) chính thức và trình ký duyệt đúng hạn mức trước khi gửi NCC."
  printf '%s\n' "2. Nhận hàng thực tế và lập Phiếu nhập kho (GRN) độc lập"
  printf '   - %s\n' "Thủ kho đối chiếu hàng thực giao với PO (đếm số lượng thực tế, kiểm tra quy cách/hạn sử dụng, không tự ý nhận hàng vượt PO khi chưa có duyệt bổ sung)."
  printf '   - %s\n' "Lập Phiếu nhập kho (GRN) ghi nhận đúng số lượng thực nhận đạt chuẩn; hàng lỗi/thiếu lập Biên bản giao nhận sai lệch có chữ ký tài xế NCC."
  printf '%s\n' "3. Kiểm tra tính hợp lệ của Hóa đơn điện tử đầu vào"
  printf '   - %s\n' "Kế toán kiểm tra file XML hóa đơn điện tử của NCC: tra cứu trạng thái hoạt động MST người bán, chữ ký số, tên/địa chỉ/MST công ty mình và nội dung hàng hóa."
  printf '   - %s\n' "Lưu trữ bản gốc XML và PDF hóa đơn vào hệ thống lưu trữ chứng từ kế toán."
  printf '%s\n' "4. Thực hiện Đối chiếu 3 chiều (3-Way Matching)"
  printf '   - %s\n' "Đối chiếu khớp hoàn toàn 3 chứng từ: [1] Đơn đặt hàng (PO: đơn giá, điều khoản) == [2] Phiếu nhập kho (GRN: số lượng thực nhận) == [3] Hóa đơn NCC (Invoice: số lượng, đơn giá, thành tiền, thuế suất)."
  printf '   - %s\n' "Khóa thanh toán (Payment Hold) ngay lập tức nếu phát hiện bất kỳ sai lệch nào về giá hoặc số lượng vượt ngưỡng dung sai cho phép; yêu cầu điều chỉnh hóa đơn hoặc xuất hóa đơn bổ sung."
  printf '%s\n' "5. Lập Đề nghị thanh toán và chi tiền đúng hạn"
  printf '   - %s\n' "Kế toán công nợ tập hợp đủ bộ hồ sơ (PR/PO + GRN + Hóa đơn XML + Biên bản đối chiếu công nợ nếu trả theo đợt) trình Kế toán trưởng/Giám đốc duyệt chi."
  printf '   - %s\n' "Thực hiện chuyển khoản ngân hàng từ tài khoản công ty vào đúng tài khoản đã đăng ký của NCC (hoặc thanh toán theo quy định không dùng tiền mặt) và gạch nợ trên hệ thống."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Nguyên tắc 3-Way Matching: Chỉ duyệt chi khi (Số lượng trên Hóa đơn <= Số lượng trên GRN <= Số lượng trên PO) VÀ (Đơn giá trên Hóa đơn == Đơn giá trên PO)."
  printf '  * %s\n' "Nguyên tắc Phân tách trách nhiệm (SoD): Người lập PO tuyệt đối không được kiêm nhiệm Thủ kho ký nhận GRN và không được kiêm nhiệm Kế toán duyệt lệnh chuyển tiền."
  printf '  * %s\n' "Quy tắc Chống thanh toán trùng: Hệ thống kế toán phải kiểm tra trùng Số hóa đơn + Ký hiệu + MST người bán trước khi hạch toán công nợ."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
