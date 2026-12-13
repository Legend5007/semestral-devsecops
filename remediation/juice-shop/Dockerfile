FROM bkimminich/juice-shop@sha256:4ad6595d7d2163136f8e54aaf6a38dea37aa1d470f46cd4da1160e659f6ccccd

LABEL org.opencontainers.image.title="Juice Shop Hardening"
LABEL org.opencontainers.image.version="20.5.0-hardening-1"
LABEL org.opencontainers.image.description="Remediacion CSP y CORS - DevSecOps I3"

USER 0

COPY hardening.js /tmp/hardening.js
COPY csp-script-hashes.json /tmp/csp-script-hashes.json

RUN ["/nodejs/bin/node", "/tmp/hardening.js"]

USER 65532

WORKDIR /juice-shop

ENTRYPOINT ["/nodejs/bin/node"]

CMD ["/juice-shop/build/app.js"]
