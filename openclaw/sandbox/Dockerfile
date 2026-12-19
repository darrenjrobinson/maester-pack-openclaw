# Sandbox image for the Maester packs: PowerShell 7 + Maester and Az.Accounts pinned. No network is needed at run time.
FROM nvcr.io/nvidia/base/ubuntu:24.04
ARG MAESTER_VERSION=3.0.0
ENV DEBIAN_FRONTEND=noninteractive
USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl wget \
 && wget -q https://packages.microsoft.com/config/ubuntu/24.04/packages-microsoft-prod.deb \
 && dpkg -i packages-microsoft-prod.deb && rm packages-microsoft-prod.deb \
 && apt-get update && apt-get install -y --no-install-recommends powershell \
 && rm -rf /var/lib/apt/lists/*
RUN pwsh -NoProfile -Command "\$ProgressPreference='SilentlyContinue'; Set-PSRepository PSGallery -InstallationPolicy Trusted; Install-Module Maester -RequiredVersion ${MAESTER_VERSION} -Scope AllUsers -Force"
ARG AZ_ACCOUNTS_VERSION=5.5.5
RUN pwsh -NoProfile -Command "\$ProgressPreference='SilentlyContinue'; Install-Module Az.Accounts -RequiredVersion ${AZ_ACCOUNTS_VERSION} -Scope AllUsers -Force"
# Maester opens its HTML report in a browser when a run ends. A sandbox has no browser, and the failed attempt printed
# an xdg-open warning over the live console. A no-op opener keeps the console clean; the report is still written.
RUN printf '#!/bin/sh\nexit 0\n' > /usr/local/bin/xdg-open && chmod 755 /usr/local/bin/xdg-open
USER ubuntu
