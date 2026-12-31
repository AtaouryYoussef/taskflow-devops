#!/usr/bin/env bash
# À lancer une seule fois : crée les 3 environnements GitHub,
# impose la validation manuelle en production et protège la branche main.
set -euo pipefail
repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)
me=$(gh api user -q .id)

for env in dev recette; do
  gh api -X PUT "repos/$repo/environments/$env" --silent
done
gh api -X PUT "repos/$repo/environments/production" --silent --input - <<EOF
{"reviewers": [{"type": "User", "id": $me}], "prevent_self_review": false}
EOF

gh api -X PUT "repos/$repo/branches/main/protection" --silent --input - <<'EOF'
{
  "required_status_checks": {
    "strict": false,
    "contexts": ["Tests et qualité", "Infrastructure et secrets", "Image Docker"]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": {"required_approving_review_count": 0},
  "restrictions": null
}
EOF
echo "OK : environnements créés, production protégée, branche main protégée."
