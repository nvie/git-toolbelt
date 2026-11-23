bats_require_minimum_version 1.5.0

load helpers

@test "leaves staged changes staged and out of the separator commit" {
    init_repo
    echo "hello" > foo.txt
    git add foo.txt

    run git separator

    [ "$status" -eq 0 ]
    [ -z "$(git diff-tree --no-commit-id -r HEAD)" ]
    [ "$(git log -1 --format=%s)" = "------------------------------------------------------------------------" ]
    [ "$(git diff --cached --name-status)" = "$(printf 'A\tfoo.txt')" ]
}

@test "adds the separator on top of the current branch" {
    init_repo
    before="$(git rev-parse HEAD)"

    run git separator

    [ "$status" -eq 0 ]
    [ "$(git rev-parse HEAD~1)" = "$before" ]
    [ "$(git symbolic-ref HEAD)" = "refs/heads/main" ]
}

@test "leaves unstaged changes and untracked files untouched" {
    init_repo
    echo "v1" > tracked.txt
    git add tracked.txt
    git commit -q -m "Add tracked.txt"
    echo "v2" > tracked.txt
    echo "new" > untracked.txt

    run git separator

    [ "$status" -eq 0 ]
    [ -z "$(git diff-tree --no-commit-id -r HEAD)" ]
    [ "$(git status --porcelain)" = "$(printf ' M tracked.txt\n?? untracked.txt')" ]
}

@test "works on a detached HEAD" {
    init_repo
    git checkout -q --detach
    before="$(git rev-parse HEAD)"

    run git separator

    [ "$status" -eq 0 ]
    [ "$(git rev-parse HEAD~1)" = "$before" ]
    [ "$(git rev-parse main)" = "$before" ]
}

@test "works with every kind of status change at once" {
    init_repo
    printf 'a\n' > modified.txt
    printf 'a\n' > deleted.txt
    printf 'a\n' > staged-deleted.txt
    printf 'a\n' > renamed.txt
    printf 'a\n' > conflicted.txt
    git add .
    git commit -q -m "Add files"
    git checkout -q -b other
    printf 'other\n' > conflicted.txt
    git commit -q -am "Change on other"
    git checkout -q main
    printf 'main\n' > conflicted.txt
    git commit -q -am "Change on main"
    git merge -q other >/dev/null 2>&1 || true
    tree="$(git rev-parse HEAD^{tree})"
    printf 'b\n' > modified.txt
    rm deleted.txt
    git rm -q staged-deleted.txt
    git mv renamed.txt moved.txt
    printf 'new\n' > staged-new.txt
    git add staged-new.txt
    printf 'new\n' > untracked.txt
    status_before="$(git status --porcelain)"

    run git separator

    [ "$status" -eq 0 ]
    [ "$(git rev-parse HEAD^{tree})" = "$tree" ]
    [ "$(git status --porcelain)" = "$status_before" ]
}
