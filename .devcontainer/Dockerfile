# RUST_VERSION and TZ are injected by docker-compose.yml. RUST_VERSION is a tag
# prefix of the official rust image.
ARG RUST_VERSION=1.101

FROM rust:${RUST_VERSION}-slim-trixie AS toolchain

# rust-src: standard library navigation. llvm-tools: used by cargo-llvm-cov.
# rust-analyzer: for agents and terminal editors; VS Code bundles its own.
# rustup stays usable by the vscode user, as in the official image (a+w).
RUN rustup component add clippy llvm-tools rust-analyzer rust-src rustfmt \
    && chmod -R a+w "$RUSTUP_HOME"

# Cargo subcommands without an equivalent in the toolchain, as released binaries:
# compiling them would take minutes. Update the version and both checksums.
FROM mcr.microsoft.com/devcontainers/base:2-trixie AS tools

ARG CARGO_DENY_VERSION=0.22.3
ARG CARGO_LLVM_COV_VERSION=0.9.4

RUN set -eu; \
    case "$(uname -m)" in \
      x86_64) \
        deny=f035cdae94653ba549241b4ef9e442b35649e9f7f5c1ee462381571763a9ff8c; \
        cov=bbb821cd0a04d712d80a667724b86139373fdf534e51cdbf158ece6d90613267 ;; \
      aarch64) \
        deny=7058ed596d0c395c793f8b9da2a5f9c1701bcf80988bead0e3774b30fc15b68d; \
        cov=b167ba9b715c7d250583b39e7f5c69ede91e68eafe0d40d2b447b13bb4278505 ;; \
      *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;; \
    esac; \
    target="$(uname -m)-unknown-linux-musl"; \
    cd /tmp; \
    curl -fsSL --retry 3 -o deny.tar.gz "https://github.com/EmbarkStudios/cargo-deny/releases/download/${CARGO_DENY_VERSION}/cargo-deny-${CARGO_DENY_VERSION}-${target}.tar.gz"; \
    curl -fsSL --retry 3 -o cov.tar.gz "https://github.com/taiki-e/cargo-llvm-cov/releases/download/v${CARGO_LLVM_COV_VERSION}/cargo-llvm-cov-${target}.tar.gz"; \
    printf '%s  deny.tar.gz\n%s  cov.tar.gz\n' "$deny" "$cov" | sha256sum -c -; \
    mkdir /tools; \
    tar -xzf deny.tar.gz -C /tools --strip-components=1 "cargo-deny-${CARGO_DENY_VERSION}-${target}/cargo-deny"; \
    tar -xzf cov.tar.gz -C /tools cargo-llvm-cov; \
    chown root:root /tools/*; chmod 755 /tools/*

# The generic image provides the vscode user, sudo, Git and Make. The Rust one
# from the same project does not offer a tag per Rust version.
FROM mcr.microsoft.com/devcontainers/base:2-trixie AS development

ARG TZ=America/Belem

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=${TZ}
ENV RUSTUP_HOME=/usr/local/rustup
# Registry cache, credentials and `cargo install` binaries live in the
# cargo_home volume; the toolchain itself stays in the image
ENV CARGO_HOME=/home/vscode/.cargo
ENV PATH=/home/vscode/.cargo/bin:/usr/local/cargo/bin:$PATH
# Private Git dependencies use the credentials configured in Git
ENV CARGO_NET_GIT_FETCH_WITH_CLI=true

# build-essential and pkg-config: linker, and crates that compile or find C code
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential fish pkg-config \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

COPY --from=toolchain /usr/local/rustup /usr/local/rustup
COPY --from=toolchain /usr/local/cargo/bin /usr/local/cargo/bin
COPY --from=tools /tools /usr/local/bin

RUN ln -snf /usr/share/zoneinfo/${TZ} /etc/localtime \
    && echo ${TZ} > /etc/timezone

# /etc/profile resets PATH in login shells
RUN echo 'export PATH="$CARGO_HOME/bin:/usr/local/cargo/bin:$PATH"' > /etc/profile.d/cargo.sh

# New named volumes copy the ownership of these directories
RUN install -d -o vscode -g vscode /home/vscode/.cargo /home/vscode/.claude

# fish becomes the default shell in make setup-shell, after the image is built.
# Changing it here breaks tools that run `su vscode -c "..."` with a POSIX script.

USER vscode

CMD ["fish"]
