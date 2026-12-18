<#
.SYNOPSIS
PowerShell runner for standalone skill repository rtl-procure-to-pay-p2p-control.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/rtl-procure-to-pay-p2p-control'
)

$ErrorActionPreference = 'Stop'
$SkillId = '214'
$SkillSlug = 'rtl-procure-to-pay-p2p-control'
$RepoUrl = 'https://github.com/vbc-official/rtl-procure-to-pay-p2p-control.git'

$RequiredInputs = @(
    @{ Field = 'Ma trận phân quyền duyệt chi'; Detail = 'Hạn mức phê duyệt Đề nghị mua hàng (PR) và Đơn đặt hàng (PO) theo từng cấp quản lý (Trưởng bộ phận, KTT, Giám đốc).' },
    @{ Field = 'Dữ liệu đơn hàng & Kho'; Detail = 'Đơn đặt hàng (PO) đã duyệt, Phiếu nhập kho thực tế (GRN) do thủ kho lập và Biên bản kiểm tra chất lượng (nếu có).' },
    @{ Field = 'Hóa đơn & Chứng từ NCC'; Detail = 'Hóa đơn điện tử (file XML/PDF) do nhà cung cấp phát hành, Phiếu giao hàng và Hợp đồng/Báo giá.' },
    @{ Field = 'Chính sách công nợ'; Detail = 'Điều khoản thanh toán (tạm ứng, trả ngay, công nợ Net 15/30/45 ngày) và thông tin tài khoản ngân hàng thụ hưởng của NCC.' }
)
$Checklist = @(
    'Lưu đồ quy trình Procure-to-Pay (P2P) chuẩn kèm ma trận phân quyền duyệt chi (DOA).',
    'Bảng kiểm soát Đối chiếu 3 chiều (PO - GRN - Invoice) trước khi thanh toán.',
    'Checklist kiểm tra tính hợp pháp, hợp lệ của Hóa đơn điện tử đầu vào (file XML).',
    'Mẫu Biên bản giao nhận sai lệch (Shortage/Damage Report) khi nhập kho.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Kiểm soát quy trình mua hàng đến thanh toán (Procure-to-Pay) 3 chiều'
            Category = 'Bán lẻ, POS, Kho vận & Chuỗi cung ứng'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
