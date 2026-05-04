# Laz Skill Installer (Windows PowerShell)
$ErrorActionPreference = "Stop"

$Repo = "https://github.com/fullhdken/laz-skill.git"
$Target = "$env:USERPROFILE\.opencode\skills\laz"

if (Test-Path "$Target\.git") {
    Write-Host "[laz] 已安装，正在更新..."
    Push-Location $Target
    git pull --ff-only
    Pop-Location
} else {
    Write-Host "[laz] 首次安装..."
    git clone $Repo $Target
}

# 首次运行：从模板生成本地 stats.yaml
if (-not (Test-Path "$Target\protocol\stats.yaml")) {
    Copy-Item "$Target\protocol\stats.yaml.example" "$Target\protocol\stats.yaml"
    Write-Host "[laz] 已创建本地统计数据文件"
}

Write-Host "[laz] 完成。在 OpenCode 中输入 'laz' 即可使用。"
