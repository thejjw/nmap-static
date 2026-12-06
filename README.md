# nmap static builds

GitHub Actions builds the upstream 7.993 source for Linux x86-64 and ARM64 with musl. The workflow uploads archives and SHA-256 manifests for verification.

GitHub Releases carry the original upstream source archives and upstream sources
for the linked runtime libraries, alongside the binary archives and checksums.
The GitHub-generated source archives contain the build recipes.

The sources/ directory tracks the original archives and SHA-256 manifest.
Build jobs consume these committed source files.
