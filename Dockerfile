FROM python:3.14-slim AS minimal

ENV VERSION_COSIGN=3.1.3 \
    VERSION_CT=0.9.0 \
    VERSION_HELM=4.3.2 \
    VERSION_HELM_DIFF=v3.15.15 \
    ANSIBLE_COMMON_VERSION=v0.11.1

RUN set -x \
 && apt-get update \
 && apt-get install --yes --no-install-recommends \
        ca-certificates \
        curl \
        connect-proxy \
        git \
        gnupg \
        make \
        openssh-client \
        rsync \
        sshpass \
 && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4 | bash -s -- --version "v${VERSION_HELM}" \
 && curl -sL https://github.com/databus23.gpg | gpg --import \
 && gpg --list-keys --with-fingerprint EA17A2A206AFF8CD \
 && helm plugin install https://github.com/databus23/helm-diff/releases/download/${VERSION_HELM_DIFF}/helm-diff-linux-amd64.tgz \
 && python3 -m pip install --disable-pip-version-check --no-cache-dir \
        ansible-core==2.22.0 \
        ansible==15.0.0 \
        # unfortunately we cannot go to the latest bcrypt because passlib uses it wrong and it throws some confusing output, see: https://github.com/pyca/bcrypt/issues/684
        bcrypt==4.0.1 \
        humanfriendly==10.0 \
        Jinja2==3.1.6 \
        jmespath==1.1.0 \
        kubernetes==37.0.3 \
        netaddr==1.3.0 \
        opencontainers==0.0.15 \
        passlib==1.7.4 \
        ansible-pylibssh==1.4.0 \
        pyjwt==2.15.1 \
 && curl -Lo ct https://github.com/coreos/container-linux-config-transpiler/releases/download/v${VERSION_CT}/ct-v${VERSION_CT}-x86_64-unknown-linux-gnu \
 && chmod +x ct \
 && mv ct /usr/local/bin/ \
 && curl -Lo cosign https://github.com/sigstore/cosign/releases/download/v${VERSION_COSIGN}/cosign-linux-amd64 \
 && chmod +x cosign \
 && mv cosign /bin/ \
 && bash -c 'mkdir -p /usr/share/ansible/collections/ansible_collections/metalstack/base/plugins/{action,modules}' \
 && curl -Lo /usr/share/ansible/collections/ansible_collections/metalstack/base/plugins/action/metal_stack_release_vector.py https://raw.githubusercontent.com/metal-stack/ansible-common/${ANSIBLE_COMMON_VERSION}/action_plugins/metal_stack_release_vector.py \
 && curl -Lo /usr/share/ansible/collections/ansible_collections/metalstack/base/plugins/modules/metal_stack_release_vector.py https://raw.githubusercontent.com/metal-stack/ansible-common/${ANSIBLE_COMMON_VERSION}/library/metal_stack_release_vector.py

COPY ansible.cfg /etc/ansible/ansible.cfg
COPY gai.conf /etc/gai.conf

ENTRYPOINT []

FROM minimal AS withcloudproviders

ENV METAL_STACK_CLOUD_CLI_VERSION=v0.5.8 \
 CLOUD_SDK_VERSION=594.0.0 \
 PATH=/google-cloud-sdk/bin:$PATH

RUN curl -LO https://github.com/metal-stack-cloud/cli/releases/download/${METAL_STACK_CLOUD_CLI_VERSION}/metal-linux-amd64 \
 && chmod +x metal-linux-amd64 \
 && mv metal-linux-amd64 /usr/local/bin/metal \
 && metal --version \
 && curl -O https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-sdk-${CLOUD_SDK_VERSION}-linux-x86_64.tar.gz \
 && tar xzf google-cloud-sdk-${CLOUD_SDK_VERSION}-linux-x86_64.tar.gz \
 && rm google-cloud-sdk-${CLOUD_SDK_VERSION}-linux-x86_64.tar.gz \
 && gcloud config set core/disable_usage_reporting true \
 && gcloud config set component_manager/disable_update_check true \
 && gcloud config set metrics/environment github_docker_image \
 && gcloud components install gke-gcloud-auth-plugin \
 && rm -rf /google-cloud-sdk/.install/.backup \
 && gcloud --version
