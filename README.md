# brow6el RPMs

Packaging for [brow6el](https://codeberg.org/janantos/brow6el) in [greg-at-redhat/brow6el](https://copr.fedorainfracloud.org/coprs/greg-at-redhat/brow6el/).

```bash
sudo dnf copr enable greg-at-redhat/brow6el
sudo dnf install brow6el
```

The browser bundles the Linux x86_64 Chromium Embedded Framework (CEF).
The spec pins the CEF version and SHA-256 separately. When upstream changes
CEF, review the new archive and update both pins before rerunning the workflow.

## Release builds

GitHub Actions checks for a newer stable vMAJOR.MINOR.PATCH release every
six hours. It pins the source commit and SHA-256 in the spec, then creates
a `brow6el-VERSION-RELEASE` tag. The tag creation webhook tells COPR to
build that revision. An occasional empty commit keeps scheduled checks
active during long gaps between releases.

Run **Build new brow6el releases** manually to check immediately. For a
packaging change, increment Release in the spec before running the workflow.
To retry an existing tag, use **Rebuild** on the COPR build page.

## Local build

With curl, make, and rpm-build installed, run from the repository root:

```bash
make -f .copr/Makefile srpm
sudo dnf builddep dist/brow6el-*.src.rpm
rpmbuild --rebuild dist/brow6el-*.src.rpm
```

Only source preparation needs network access. Enable the COPR for libsixel-devel on systems that lack it.
