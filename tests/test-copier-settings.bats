#!/usr/bin/env bats
# Test copier template settings for common misconfigurations.
# Run: bats tests/test-copier-settings.bats

# Setup: find the boilerplate root
setup() {
    BATS_ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
}

# Test 1: All copier.yml/yaml files use _subdirectory: files (not dynamic paths)
@test "all copier configs use _subdirectory: files (no dynamic paths)" {
    local copier_files
    copier_files=$(find "$BATS_ROOT" -name "copier.y*ml" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$copier_files" ] || skip "no copier files found"

    local failed=0
    for f in $copier_files; do
        local subdir
        subdir=$(grep -E '^_subdirectory:' "$f" | head -1 | sed 's/^_subdirectory:[[:space:]]*//' | tr -d '"'"'"'')
        if [[ "$subdir" != "files" ]]; then
            echo "FAIL: $f has _subdirectory: '$subdir' (expected 'files')" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

# Test 2: All copier configs use _templates_suffix: .jinja
@test "all copier configs use _templates_suffix: .jinja" {
    local copier_files
    copier_files=$(find "$BATS_ROOT" -name "copier.y*ml" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$copier_files" ] || skip "no copier files found"

    local failed=0
    for f in $copier_files; do
        local suffix
        suffix=$(grep -E '^_templates_suffix:' "$f" | head -1 | sed 's/^_templates_suffix:[[:space:]]*//' | tr -d '"'"'"'')
        if [[ "$suffix" != ".jinja" ]]; then
            echo "FAIL: $f has _templates_suffix: '$suffix' (expected '.jinja')" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

# Test 3: No duplicate _subdirectory or _templates_suffix in any copier file
@test "no copier file has duplicate _subdirectory or _templates_suffix" {
    local copier_files
    copier_files=$(find "$BATS_ROOT" -name "copier.y*ml" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$copier_files" ] || skip "no copier files found"

    local failed=0
    for f in $copier_files; do
        local count_subdir count_suffix
        count_subdir=$(grep -cE '^_subdirectory:' "$f")
        count_suffix=$(grep -cE '^_templates_suffix:' "$f")
        if [ "$count_subdir" -gt 1 ]; then
            echo "FAIL: $f has $count_subdir _subdirectory entries (expected 1)" >&3
            failed=1
        fi
        if [ "$count_suffix" -gt 1 ]; then
            echo "FAIL: $f has $count_suffix _templates_suffix entries (expected 1)" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

# Test 4: No .tmpl files contain unrendered Jinja syntax (should be .jinja)
@test "no .tmpl files contain Jinja syntax (should be renamed to .jinja)" {
    local tmpl_files
    tmpl_files=$(find "$BATS_ROOT" -name "*.tmpl" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*" \
        -not -path "*/internal-docs/*")

    [ -n "$tmpl_files" ] || skip "no .tmpl files found"

    local failed=0
    for f in $tmpl_files; do
        if grep -qE '\{\{.*\}\}' "$f" 2>/dev/null; then
            echo "FAIL: $f contains Jinja syntax but has .tmpl suffix (should be .jinja)" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

# Test 5: No package.json template uses "*" as a dependency version specifier
@test "no package.json template uses '*' as a dependency version specifier" {
    local pkg_files
    pkg_files=$(find "$BATS_ROOT" -name "package.json.jinja" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$pkg_files" ] || skip "no package.json.jinja files found"

    local failed=0
    while IFS= read -r f; do
        # Only check lines inside dependencies/devDependencies blocks
        # Extract dependency blocks and check for "*" versions
        # Allow "workspace:*" and "catalog:" — only flag bare "*"
        local dep_lines
        dep_lines=$(python3 -c "
import json, sys, re
with open('$f') as fh:
    content = fh.read()
# Find all dependency entries: \"pkg-name\": \"version\"
# Match inside dependencies/devDependencies/peerDependencies/optionalDependencies
# Skip engines, devEngines, packageManager, version fields
for m in re.finditer(r'\"((?:dependencies|devDependencies|peerDependencies|optionalDependencies)\"\s*:\s*\{)([^}]*)\}', content):
    block = m.group(2)
    for dep_match in re.finditer(r'\"([^\"]+)\"\s*:\s*\"([^\"]+)\"', block):
        pkg, ver = dep_match.group(1), dep_match.group(2)
        if ver == '*' and pkg != 'workspace':
            print(f'{pkg}: {ver}')
" 2>/dev/null)
        if [ -n "$dep_lines" ]; then
            echo "FAIL: $f has dependency entries with '\"*\"' version:" >&3
            echo "$dep_lines" >&3
            failed=1
        fi
    done <<< "$pkg_files"
    [ "$failed" -eq 0 ]
}

# Test 6: No duplicate copier.yml and copier.yaml in the same directory
@test "no directory has both copier.yml and copier.yaml" {
    local copier_files dirs_with_both
    copier_files=$(find "$BATS_ROOT" -name "copier.y*ml" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$copier_files" ] || skip "no copier files found"

    local failed=0
    for f in $copier_files; do
        local dir
        dir=$(dirname "$f")
        if [ -f "$dir/copier.yml" ] && [ -f "$dir/copier.yaml" ]; then
            echo "FAIL: $dir has both copier.yml and copier.yaml" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

@test "no env example templates remain in apps or packages" {
    local env_examples
    env_examples=$(find "$BATS_ROOT/apps" "$BATS_ROOT/packages" -type f \
        \( -name ".env.example*" -o -name "env.example*" \) \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" 2>/dev/null)

    if [ -n "$env_examples" ]; then
        echo "FAIL: env example templates remain:" >&3
        echo "$env_examples" >&3
        return 1
    fi
}

@test "varlock-managed templates do not use dotenv or compose env-file flags" {
    local offenders
    offenders=$(rg -n -e 'dotenv' -e '--env-file' -e 'ENV_FILE' \
        "$BATS_ROOT/apps/web/typescript/nextjs" \
        "$BATS_ROOT/apps/plugins/browser-extension" \
        "$BATS_ROOT/apps/plugins/mcp/mcp-server" \
        "$BATS_ROOT/apps/infrastructure/docker" \
        "$BATS_ROOT/packages/category/web/domain/package-name/python3" \
        "$BATS_ROOT/_shared" 2>/dev/null || true)

    if [ -n "$offenders" ]; then
        echo "FAIL: legacy dotenv/env-file references remain:" >&3
        echo "$offenders" >&3
        return 1
    fi
}

@test "every execute workflow template has a matching verify workflow template" {
    local execute_templates
    execute_templates=$(find "$BATS_ROOT" -name '{{package_name}}-execute.md.jinja' \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$execute_templates" ] || skip "no execute workflow templates found"

    local failed=0
    for execute_template in $execute_templates; do
        local verify_template
        verify_template="$(dirname "$execute_template")/{{package_name}}-verify.md.jinja"
        if [ ! -f "$verify_template" ]; then
            echo "FAIL: missing verify workflow beside $execute_template" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

@test "verify workflow templates use the shared verify partial" {
    local verify_templates
    verify_templates=$(find "$BATS_ROOT" -name '{{package_name}}-verify.md.jinja' \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$verify_templates" ] || skip "no verify workflow templates found"

    local expected='{% include "partials.bak/partials/dot_agents/workflows/this-project-verify.md.jinja" %}'
    local failed=0
    for verify_template in $verify_templates; do
        if [ "$(cat "$verify_template")" != "$expected" ]; then
            echo "FAIL: $verify_template does not exactly include the shared verify partial" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}

@test "execute workflow shared partial includes the verification acceptance pass" {
    grep -q 'this-project-verify.md.jinja' \
        "$BATS_ROOT/_shared/partials/dot_agents/workflows/this-project-execute.md.jinja" || {
        echo "FAIL: execute partial does not include this-project-verify.md.jinja" >&3
        return 1
    }
}

@test "every copier template materializes execute git and verify workflows" {
    local copier_files
    copier_files=$(find "$BATS_ROOT" -name "copier.y*ml" \
        -not -path "*/node_modules/*" \
        -not -path "*/experiments/*" \
        -not -path "*/.git/*")

    [ -n "$copier_files" ] || skip "no copier files found"

    local failed=0
    for copier_file in $copier_files; do
        local template_root workflow_dir
        template_root=$(dirname "$copier_file")
        if [ "$(basename "$template_root")" = "files" ]; then
            workflow_dir="$template_root/.agents/workflows"
        else
            workflow_dir="$template_root/files/.agents/workflows"
        fi

        for kind in execute git verify; do
            if [ ! -f "$workflow_dir/{{package_name}}-${kind}.md.jinja" ]; then
                echo "FAIL: missing $workflow_dir/{{package_name}}-${kind}.md.jinja for $copier_file" >&3
                failed=1
            fi
        done
    done
    [ "$failed" -eq 0 ]
}

# Test 13: Post-copy validation must not treat GitHub Actions expressions as copier artifacts
@test "post-copy validation excludes github actions expressions" {
    local copier_files
    copier_files=$(grep -l "Unrendered Jinja artifacts" \
        $(find "$BATS_ROOT" -name "copier.y*ml" \
            -not -path "*/node_modules/*" \
            -not -path "*/experiments/*" \
            -not -path "*/.git/*") 2>/dev/null)

    [ -n "$copier_files" ] || skip "no post-copy validation tasks found"

    local failed=0
    for f in $copier_files; do
        if grep -Fq '{{[[:space:]]*[^}]*}}' "$f"; then
            echo "FAIL: $f uses a generic {{ ... }} matcher that flags non-copier template syntax" >&3
            failed=1
        fi
        if ! grep -Fq '\${{' "$f"; then
            echo "FAIL: $f does not explicitly exclude GitHub Actions \${{ ... }} expressions" >&3
            failed=1
        fi
    done
    [ "$failed" -eq 0 ]
}
