$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding = [System.Text.Encoding]::UTF8

Set-Location -LiteralPath $PSScriptRoot

python .\story-posters.py
if (-not $? -or $LASTEXITCODE -ne 0) {
  Write-Host "Failed to update story-posters.json. Check Python and the story folders."
  exit 1
}

Write-Host ""
Write-Host "[상태 확인]"
git status --short
if ($LASTEXITCODE -ne 0) {
  Write-Host ""
  Write-Host "Git 상태를 확인하지 못했습니다."
  exit 1
}

Write-Host ""
Write-Host "[변경 요약]"
git diff --stat

Write-Host ""
$continue = Read-Host "위 변경 사항을 커밋하시겠습니까? (y/N)"
if ($continue -notmatch '^(y|Y)$') {
  Write-Host "커밋을 취소했습니다."
  exit 0
}

Write-Host ""
$message = Read-Host "커밋 메시지를 입력하세요"
if ([string]::IsNullOrWhiteSpace($message)) {
  $message = "Update site"
}

Write-Host ""
Write-Host "[스테이징]"
git rm -r --cached --ignore-unmatch --quiet -- test
if ($LASTEXITCODE -ne 0) {
  Write-Host "test 폴더 제외 처리에 실패했습니다."
  exit 1
}
git add .
if ($LASTEXITCODE -ne 0) {
  Write-Host ""
  Write-Host "파일을 스테이징하지 못했습니다."
  exit 1
}

$localOnlyFiles = @(
  "editor.html",
  "editor.js",
  "version-editor.html",
  "version-editor.js",
  "deck-editor.html",
  "deck-editor.js",
  "pickup-editor.html",
  "pickup-editor.js",
  "story-editor.html",
  "story-editor.js",
  "character-editor.html",
  "character-editor.js"
)

Write-Host "로컬 전용 에디터 파일은 커밋에서 제외합니다."
foreach ($file in $localOnlyFiles) {
  git rm --cached --ignore-unmatch --quiet -- $file
  if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "$file 제외 처리에 실패했습니다."
    exit 1
  }
}

Write-Host ""
Write-Host "[커밋]"
git commit -m $message
if ($LASTEXITCODE -ne 0) {
  Write-Host ""
  Write-Host "커밋할 변경 사항이 없거나 커밋에 실패했습니다."
  exit 1
}

Write-Host ""
$push = Read-Host "GitHub main 브랜치로 푸시하시겠습니까? (y/N)"
if ($push -notmatch '^(y|Y)$') {
  Write-Host "푸시는 하지 않았습니다."
  exit 0
}

Write-Host ""
Write-Host "[푸시]"
git push
if ($LASTEXITCODE -ne 0) {
  Write-Host ""
  Write-Host "푸시에 실패했습니다."
  exit 1
}

Write-Host ""
Write-Host "완료했습니다. Cloudflare Pages가 잠시 후 자동 배포합니다."
