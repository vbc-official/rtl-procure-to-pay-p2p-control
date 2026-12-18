#!/usr/bin/env python3
"""Python runner and input validator for rtl-procure-to-pay-p2p-control."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "214",
  "slug": "rtl-procure-to-pay-p2p-control",
  "title": "Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều",
  "description": "Thiết lập quy trình kiểm soát nội bộ từ Đề nghị mua hàng (PR), Đơn đặt hàng (PO), Phiếu nhập kho (GRN) đến Hóa đơn thanh toán (Invoice) theo nguyên tắc đối chiếu 3 chiều (3-Way Matching) chống gian lận và thanh toán nhầm.",
  "category": "Bán lẻ, POS, Kho vận & Chuỗi cung ứng",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Ma trận phân quyền duyệt chi",
      "detail": "Hạn mức phê duyệt Đề nghị mua hàng (PR) và Đơn đặt hàng (PO) theo từng cấp quản lý (Trưởng bộ phận, KTT, Giám đốc)."
    },
    {
      "field": "Dữ liệu đơn hàng & Kho",
      "detail": "Đơn đặt hàng (PO) đã duyệt, Phiếu nhập kho thực tế (GRN) do thủ kho lập và Biên bản kiểm tra chất lượng (nếu có)."
    },
    {
      "field": "Hóa đơn & Chứng từ NCC",
      "detail": "Hóa đơn điện tử (file XML/PDF) do nhà cung cấp phát hành, Phiếu giao hàng và Hợp đồng/Báo giá."
    },
    {
      "field": "Chính sách công nợ",
      "detail": "Điều khoản thanh toán (tạm ứng, trả ngay, công nợ Net 15/30/45 ngày) và thông tin tài khoản ngân hàng thụ hưởng của NCC."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Khởi tạo và phê duyệt Đề nghị mua hàng (PR) - Đơn đặt hàng (PO)",
      "actions": [
        "Bộ phận có nhu cầu (hoặc hệ thống cảnh báo ROP) lập Đề nghị mua hàng (PR) nêu rõ SKU, số lượng, lý do và ngân sách.",
        "Bộ phận Mua hàng chọn NCC theo bảng giá đã duyệt, phát hành Đơn đặt hàng (PO) chính thức và trình ký duyệt đúng hạn mức trước khi gửi NCC."
      ]
    },
    {
      "stepTitle": "Nhận hàng thực tế và lập Phiếu nhập kho (GRN) độc lập",
      "actions": [
        "Thủ kho đối chiếu hàng thực giao với PO (đếm số lượng thực tế, kiểm tra quy cách/hạn sử dụng, không tự ý nhận hàng vượt PO khi chưa có duyệt bổ sung).",
        "Lập Phiếu nhập kho (GRN) ghi nhận đúng số lượng thực nhận đạt chuẩn; hàng lỗi/thiếu lập Biên bản giao nhận sai lệch có chữ ký tài xế NCC."
      ]
    },
    {
      "stepTitle": "Kiểm tra tính hợp lệ của Hóa đơn điện tử đầu vào",
      "actions": [
        "Kế toán kiểm tra file XML hóa đơn điện tử của NCC: tra cứu trạng thái hoạt động MST người bán, chữ ký số, tên/địa chỉ/MST công ty mình và nội dung hàng hóa.",
        "Lưu trữ bản gốc XML và PDF hóa đơn vào hệ thống lưu trữ chứng từ kế toán."
      ]
    },
    {
      "stepTitle": "Thực hiện Đối chiếu 3 chiều (3-Way Matching)",
      "actions": [
        "Đối chiếu khớp hoàn toàn 3 chứng từ: [1] Đơn đặt hàng (PO: đơn giá, điều khoản) == [2] Phiếu nhập kho (GRN: số lượng thực nhận) == [3] Hóa đơn NCC (Invoice: số lượng, đơn giá, thành tiền, thuế suất).",
        "Khóa thanh toán (Payment Hold) ngay lập tức nếu phát hiện bất kỳ sai lệch nào về giá hoặc số lượng vượt ngưỡng dung sai cho phép; yêu cầu điều chỉnh hóa đơn hoặc xuất hóa đơn bổ sung."
      ]
    },
    {
      "stepTitle": "Lập Đề nghị thanh toán và chi tiền đúng hạn",
      "actions": [
        "Kế toán công nợ tập hợp đủ bộ hồ sơ (PR/PO + GRN + Hóa đơn XML + Biên bản đối chiếu công nợ nếu trả theo đợt) trình Kế toán trưởng/Giám đốc duyệt chi.",
        "Thực hiện chuyển khoản ngân hàng từ tài khoản công ty vào đúng tài khoản đã đăng ký của NCC (hoặc thanh toán theo quy định không dùng tiền mặt) và gạch nợ trên hệ thống."
      ]
    }
  ],
  "rules": [
    "Nguyên tắc 3-Way Matching: Chỉ duyệt chi khi (Số lượng trên Hóa đơn <= Số lượng trên GRN <= Số lượng trên PO) VÀ (Đơn giá trên Hóa đơn == Đơn giá trên PO).",
    "Nguyên tắc Phân tách trách nhiệm (SoD): Người lập PO tuyệt đối không được kiêm nhiệm Thủ kho ký nhận GRN và không được kiêm nhiệm Kế toán duyệt lệnh chuyển tiền.",
    "Quy tắc Chống thanh toán trùng: Hệ thống kế toán phải kiểm tra trùng Số hóa đơn + Ký hiệu + MST người bán trước khi hạch toán công nợ."
  ],
  "pitfalls": [
    "Cho phép mua hàng bằng miệng/Zalo trước rồi mới làm PO hợp thức hóa sau khi hóa đơn đã về (PO After-the-fact), làm mất tác dụng kiểm soát ngân sách.",
    "Kế toán chỉ đối chiếu PO với Hóa đơn (2-Way Matching) mà bỏ qua Phiếu nhập kho (GRN), dẫn đến trả tiền cho cả số hàng bị giao thiếu hoặc hư hỏng.",
    "Thanh toán vào tài khoản cá nhân của nhân viên kinh doanh bên bán thay vì tài khoản công ty của NCC khiến chi phí không được khấu trừ thuế GTGT và bị loại khi quyết toán thuế."
  ],
  "checklist": [
    "Lưu đồ quy trình Procure-to-Pay (P2P) chuẩn kèm ma trận phân quyền duyệt chi (DOA).",
    "Bảng kiểm soát Đối chiếu 3 chiều (PO - GRN - Invoice) trước khi thanh toán.",
    "Checklist kiểm tra tính hợp pháp, hợp lệ của Hóa đơn điện tử đầu vào (file XML).",
    "Mẫu Biên bản giao nhận sai lệch (Shortage/Damage Report) khi nhập kho."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
