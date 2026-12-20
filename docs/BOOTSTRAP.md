# Bootstrap runbook

Use native Linux x86_64, Git, Bash, Python 3, Just 1.60.0, ShellCheck, jq, Skopeo and
rootless Podman 5 with subordinate IDs configured. On a clean checkout:

```sh
just check
actionlint                  # optional local workflow check; use a current release
just build
podman image inspect localhost/fedora-atomic-niri:testing
cat output/build.txt
less output/rpms.txt
```

The build needs Quay, Fedora mirrors and GitHub codeload for
[pinned UWSM](decisions/0006.md). It runs strict bootc lint and checks Fedora
identity and release. Local edits are included in the context even though the
revision label identifies HEAD. The [M2 package transaction](PACKAGES.md)
and session defaults are applied at build time. UWSM's version appears in
`output/build.txt` alongside the input image and revision.
CI also scans the OCI archive with Syft (release SHA-256 checked against GitHub)
and saves SPDX JSON, the base index, build metadata and RPM inventory as `build-record`.
Review the [runner inventory](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md)
and upstream release commits/checksums when updating pins.

## GitHub

Enable Actions and allow the pinned actions in `.github/workflows/bootc.yml`.
Keep default token permissions read-only and fork secrets and write tokens disabled.
Protect `main` against direct pushes, require `validate`, and review workflow,
build and key changes. PRs (including stacked reviews), main pushes and manual dispatch validate.
Leave `PUBLISH_TESTING` unset for validation only. After merge:

```sh
gh workflow run bootc.yml --ref main
gh run list --workflow bootc.yml
gh run view RUN_ID --log
gh run download RUN_ID -n build-record -D output/ci
```

## Owner setup for testing publication

Create a `testing` environment restricted to the **main branch only**, with
required review. Allow package creation and give this repository Actions write
access to the [GHCR package](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry)
if it already exists. Only the publish job requests `packages: write`.
Use the existing signing key if provisioned. For initial provisioning only, use
Cosign 3.1.5 on a trusted machine from the repository root:

```sh
umask 077
keydir=$(mktemp -d)
(cd "$keydir" && COSIGN_PASSWORD='' cosign generate-key-pair)
gh secret set SIGNING_SECRET --env testing < "$keydir/cosign.key"
cp "$keydir/cosign.pub" cosign.pub
sha256sum cosign.pub
```

The template uses an empty password. Secure the private key offline and remove
the temporary copy after backup. Commit only `cosign.pub` through review; share
its fingerprint independently. Once merged, enable trusted main publication:

```sh
gh variable set PUBLISH_TESTING --body true
gh workflow run bootc.yml --ref main
```

Approve only the intended main revision. The job checks the key pair, stages a
unique candidate, signs via Cosign (public transparency log), verifies, then
copies with `--preserve-digests`. A failure may leave an unsigned candidate.
Never consume candidate tags. Set package visibility to public in package
settings after first successful publication and check anonymous access.
Use the digest in the job summary and an independently authenticated key:

```sh
ref=ghcr.io/mnnmuu/fedora-atomic-niri@sha256:REPLACE_WITH_64_HEX_DIGITS
cosign verify --new-bundle-format=false --key cosign.pub "$ref"
```

This verifies the signed digest only. Host enforcement and rollback need
separate VM tests. To pause publication, `gh variable delete PUBLISH_TESTING`.

## First publication

On 2026-12-20, [PR validation](https://github.com/mnnmuu/fedora-atomic-niri/actions/runs/50611164625)
and [main validation](https://github.com/mnnmuu/fedora-atomic-niri/actions/runs/50611843835)
passed without publication. The approved [manual run](https://github.com/mnnmuu/fedora-atomic-niri/actions/runs/50612119759)
built revision `9266a002d4c59fe0def15e7e32f9ed7aa9920e59` from the amd64
digest in [ADR 0004](decisions/0004.md), recorded 540 RPMs and an SPDX 2.3
SBOM, signed the candidate and advanced `testing`. Anonymous GHCR manifest
and config retrieval confirmed the digest, platform and revision. Cosign
3.1.5 verified the claims, signature and transparency log evidence locally.
The legacy bundle flag is deprecated; review before upgrading.

```sh
ref=ghcr.io/mnnmuu/fedora-atomic-niri@sha256:1d61b485076b79cdccd523e9601fd417eee683d908c9161f8c29b31f68176f70
cosign verify --new-bundle-format=false --key "$HOME/.local/share/fedora-atomic-niri/cosign.pub" "$ref"
```
