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

# If any dependency installed ibflex from PyPI/git, replace it with the maintained fork.
RUN uv pip install --python /opt/venv/bin/python --reinstall "git+https://github.com/agusalex/ibflex"

RUN touch /var/log/cron.log \
    && (crontab -l 2>/dev/null || true; echo "10 23 * * * /bin/bash /myData/cron.daily > /myData/cron.log 2>&1") | crontab -

# The Fava port, entrypoint (tini) and default command are inherited from the upstream image.
