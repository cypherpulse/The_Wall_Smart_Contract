# PowerShell script to add and commit each change separately

# Reset staged changes to make them untracked
git reset

# Get list of modified files
$modifiedFiles = git diff --name-only

# Get list of untracked files
$untrackedFiles = git ls-files --others --exclude-standard

# Commit each modified file
foreach ($file in $modifiedFiles) {
    git add $file
    $commitMessage = "Update $file`: Base Ethereum L2 Blockchain network, upgradable contract using OpenZeppelin and security through anonymity"
    git commit -m $commitMessage
}

# Commit each untracked file
foreach ($file in $untrackedFiles) {
    git add $file
    $commitMessage = "Add $file`: Base Ethereum L2 Blockchain network, upgradable contract using OpenZeppelin and security through anonymity"
    git commit -m $commitMessage
}

Write-Host "All changes have been added and committed separately."