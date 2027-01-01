# Upstream image, pinned to the digest of tarioch/fava:latest published on 2026-11-22.
FROM docker.io/tarioch/fava@sha256:b04ebdba33ce6aa64abadae667641233b39f7a667c183388c91b8d62a87f87b8

# Extra runtime tools on top of the upstream image.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ghostscript git cron \
    && rm -rf /var/lib/apt/lists/*

# Apply upstream main's dependency lock on top of the base image, which can lag
# behind main (for example fava 1.30.16 vs 1.31).
COPY pyproject.toml uv.lock /project/
RUN uv sync --locked --project /project

COPY requirements.txt /tmp/requirements.txt

# Upstream installs its dependencies into /opt/venv with uv and no longer ships pip.
RUN uv pip install --python /opt/venv/bin/python -r /tmp/requirements.txt

# Upstream ibflex 1.2 already contains the Flex period/fd/td overrides that
# previously required the agusalex fork, so no custom reinstall is needed.
# ibflex is pinned to 1.3 in requirements.txt (fixes infinite polling on
# HTTP errors); tarioch's lockfile still has 1.2.
#
# IBKR retired the gdcdyn host: its current documented Flex endpoints are
# both on ndcdyn, but SendRequest responses still carry a <Url> pointing at
# gdcdyn, which fails to resolve on some resolvers. Every ibflex release
# prefers that <Url>, so force the documented ndcdyn STMT_URL instead.
RUN CLIENT=$(python -c 'import ibflex.client; print(ibflex.client.__file__)') \
    && sed -i 's/url=stmt_access\.Url or STMT_URL,/url=STMT_URL,/' "$CLIENT" \
    && grep -q 'url=STMT_URL,' "$CLIENT" \
    && ! grep -q 'stmt_access\.Url or' "$CLIENT" \
    && grep -q "ndcdyn.interactivebrokers.com" "$CLIENT"

RUN touch /var/log/cron.log \
    && (crontab -l 2>/dev/null || true; echo "10 23 * * * /bin/bash /myData/cron.daily > /myData/cron.log 2>&1") | crontab -

# Strip -d/--debug/--profile from any fava invocation (e.g. via FAVA_OPTIONS
# in the container template) so the production server is always used.
COPY fava-wrapper.sh /opt/wrappers/fava
RUN chmod 755 /opt/wrappers/fava
ENV PATH="/opt/wrappers:/opt/venv/bin:/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin"

# The Fava port, entrypoint (tini) and default command are inherited from the upstream image.
