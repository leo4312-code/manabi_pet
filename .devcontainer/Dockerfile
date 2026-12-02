FROM debian:bookworm-slim

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git openssh-client unzip xz-utils zip \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1000 vscode \
    && useradd --uid 1000 --gid vscode --create-home --shell /bin/bash vscode \
    && install -d -o vscode -g vscode /opt/flutter-sdk

COPY --chmod=755 install-flutter.sh /usr/local/bin/install-manabi-flutter

ENV PATH="/opt/flutter-sdk/flutter/bin:${PATH}" \
    FLUTTER_SUPPRESS_ANALYTICS=true \
    DART_SUPPRESS_ANALYTICS=true

USER vscode
RUN install-manabi-flutter /opt/flutter-sdk \
    && flutter --version \
    && flutter precache --web

# Debian resets PATH in login shells, including the dev container's environment probe.
USER root
RUN printf '%s\n' 'export PATH="/opt/flutter-sdk/flutter/bin:$PATH"' > /etc/profile.d/manabi-flutter.sh

USER vscode
