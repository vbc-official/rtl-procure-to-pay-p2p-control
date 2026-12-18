import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
