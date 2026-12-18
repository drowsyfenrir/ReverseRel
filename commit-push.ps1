$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding = [System.Text.Encoding]::UTF8

Set-Location -LiteralPath $PSScriptRoot

python .\story-posters.py
if (-not $? -or $LASTEXITCODE -ne 0) {
  Write-Host "Failed to update story-posters.json. Check Python and the story folders."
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

$exclusions = @(":(exclude)test") + @($localOnlyFiles | ForEach-Object { ":(exclude)$_" })
Write-Host "[상태 확인]"
$changes = git status --short -- . @exclusions
if ($LASTEXITCODE -ne 0) {
  Write-Host "Git 상태를 확인하지 못했습니다."
  exit 1
}

if ($changes) {
  $changes | ForEach-Object { Write-Host $_ }
  Write-Host ""
  Write-Host "[변경 요약]"
  git --no-pager diff --stat HEAD -- . @exclusions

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

  Write-Host "로컬 전용 에디터 파일은 커밋에서 제외합니다."
  foreach ($file in $localOnlyFiles) {
    git rm --cached --ignore-unmatch --quiet -- $file
    if ($LASTEXITCODE -ne 0) {
      Write-Host ""
      Write-Host "$file 제외 처리에 실패했습니다."
      exit 1
    }
  }

  git diff --cached --quiet
  if ($LASTEXITCODE -eq 1) {
    Write-Host "[커밋]"
    git commit -m $message
    if ($LASTEXITCODE -ne 0) {
      Write-Host "커밋에 실패했습니다."
      exit 1
    }
  } elseif ($LASTEXITCODE -ne 0) {
    Write-Host "스테이징 상태를 확인하지 못했습니다."
    exit 1
  }
} else {
  Write-Host "새로 커밋할 변경 사항이 없습니다."
}

$pending = git rev-list --count '@{upstream}..HEAD'
if ($LASTEXITCODE -ne 0) {
  Write-Host "추적 브랜치를 확인하지 못했습니다."
  exit 1
}
if ([int]$pending -eq 0) {
  Write-Host "푸시할 커밋이 없습니다."
  exit 0
}
Write-Host "푸시 대기 중인 커밋 $($pending)개"
git --no-pager log --oneline '@{upstream}..HEAD'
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
