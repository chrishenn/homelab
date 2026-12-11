# 1password

I migrated away from op; these are my former project uses of op.

```pwsh
function credentials {
    if (! $env:OP_SERVICE_ACCOUNT_TOKEN) {
        $env:OP_SERVICE_ACCOUNT_TOKEN = (op read op://homelab/svc/credential)
        if (! $env:OP_SERVICE_ACCOUNT_TOKEN) {
            write-host -f r "abort: OP_SERVICE_ACCOUNT_TOKEN not set and op read failed"
            return 1
        }
    }
    if (! $env:GITHUB_TOKEN) {
        $env:GITHUB_TOKEN = (op read op://homelab/github/credential)
        if (! $env:GITHUB_TOKEN) {
            write-host -f r "abort: GITHUB_TOKEN not set and op read failed"
            return 1
        }
    }
    write-host -f c "required vars set"
}
```

```bash
function vars {
	if [ "$OP_SERVICE_ACCOUNT_TOKEN" = "" ]; then
		# case: you're logged into op cli using account login
		export OP_SERVICE_ACCOUNT_TOKEN=$(mise exec op -- op read op://homelab/svc/credential)
		if [ "$OP_SERVICE_ACCOUNT_TOKEN" = "" ]; then
			echo "vars error: OP_SERVICE_ACCOUNT_TOKEN not set and op read failed"
			exit 1
		fi
	fi
	if [ "$GITHUB_TOKEN" = "" ]; then
		export GITHUB_TOKEN=$(mise exec op -- op read op://homelab/github/credential)
		if [ "$GITHUB_TOKEN" = "" ]; then
			echo "vars error: GITHUB_TOKEN not set and op read failed"
			exit 1
		fi
	fi
	echo "required vars set"
}
```
