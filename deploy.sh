#!/bin/sh
# 시내 비서실 → GitHub Pages 배포 스크립트
# 전제: sinae6666-collab/sinae-office 저장소가 존재하고 Pickle GitHub 연결이 그 저장소에 접근 가능해야 함.
# 실행: sh work/sinae-office/deploy.sh
set -u
OWNER=sinae6666-collab
REPO=sinae-office
DIR=$(cd "$(dirname "$0")" && pwd)
cd "$DIR" || exit 1

echo "== 1) 저장소 확인 =="
if ! gh repo view "$OWNER/$REPO" --json name,visibility,defaultBranchRef 2>/dev/null; then
  echo "저장소가 없습니다. (권한 또는 미생성) 중단."
  exit 2
fi

echo "== 2) 기본 브랜치 이름 확인 =="
BR=$(gh repo view "$OWNER/$REPO" --json defaultBranchRef --jq '.defaultBranchRef.name // ""')
[ -z "$BR" ] && BR=main
echo "default branch: $BR"

echo "== 3) 커밋 & 푸시 =="
git init -q 2>/dev/null
git symbolic-ref HEAD "refs/heads/$BR" 2>/dev/null || true
git add -A
git -c user.name="황시내" -c user.email="$OWNER@users.noreply.github.com" commit -q -m "시내 비서실 대시보드 (Safari용 정적 배포)" 2>/dev/null || echo "변경 없음 또는 이미 커밋됨"
git remote remove origin 2>/dev/null
git remote add origin "https://github.com/$OWNER/$REPO.git"
git push -u origin "HEAD:$BR" 2>&1 || { echo "PUSH_FAILED"; exit 3; }

echo "== 4) GitHub Pages 활성화 =="
gh api "repos/$OWNER/$REPO/pages" >/dev/null 2>&1 && echo "Pages 이미 활성화됨" || {
  gh api -X POST "repos/$OWNER/$REPO/pages" -f "source[branch]=$BR" -f "source[path]=/" 2>&1 || echo "PAGES_ENABLE_FAILED"
}

echo "== 5) 배포 URL 확인 =="
URL="https://$OWNER.github.io/$REPO/"
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  sleep 10
  CODE=$(curl -s -o /tmp/sinae_office_check.html -w '%{http_code}' "$URL")
  echo "try $i: $CODE  ($URL)"
  if [ "$CODE" = "200" ]; then
    grep -q "시내 비서실" /tmp/sinae_office_check.html && echo "CONTENT_OK" || echo "CONTENT_MISMATCH"
    exit 0
  fi
done
echo "NOT_YET_200"
exit 4
