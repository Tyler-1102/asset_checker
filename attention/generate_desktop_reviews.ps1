$ErrorActionPreference = "Stop"

$desktop = "C:\Users\SSAFY\Desktop"
$generator = Join-Path $PSScriptRoot "generate_shadow_match_review.ps1"

& $generator `
  -AssetRoot (Join-Path $desktop "puzzle_match") `
  -OutFile (Join-Path $desktop "puzzle_match_review.html") `
  -Title "Puzzle Match Review" `
  -StoreKey "puzzleMatchReview.v1" `
  -ExpectedLabels "1234" `
  -ExportFileName "puzzle_match_review.csv"

& $generator `
  -AssetRoot (Join-Path $desktop "raven_matrix") `
  -OutFile (Join-Path $desktop "raven_matrix_review.html") `
  -Title "Raven Matrix Review" `
  -StoreKey "ravenMatrixReview.v1" `
  -ExpectedLabels "1234" `
  -ExportFileName "raven_matrix_review.csv"
