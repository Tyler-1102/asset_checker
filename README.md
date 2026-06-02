# Shadow Match Review Assets

Shadow Match 문제 이미지와 선택지 이미지를 관리하고, HTML 기반 검수 페이지를 생성하기 위한 자료 저장소입니다.

## 구성

- `shadow_match/problems`: 문제 원본 이미지
- `shadow_match/choices`: 각 문제별 선택지 이미지
- `shadow_match/common`: 공통 리소스 이미지
- `generate_shadow_match_review.ps1`: 검수용 HTML 생성 스크립트
- `shadow_match_review.html`: 생성된 검수 페이지

현재 `shadow_match`에는 180개의 문제 세트와 903개의 PNG 이미지가 포함되어 있습니다.

## 검수 페이지 생성

PowerShell에서 아래 명령어를 실행하면 `shadow_match_review.html` 파일이 생성됩니다.

```powershell
.\generate_shadow_match_review.ps1 `
  -AssetRoot .\shadow_match `
  -OutFile .\shadow_match_review.html `
  -Title "Shadow Match Review" `
  -StoreKey "shadowMatchReview.v1" `
  -ExpectedLabels "ABCD" `
  -ExportFileName "shadow_match_review.csv"