# grocery-categorizer on a current python:3.11-slim, app unchanged. Upstream's image
# (julianpoy/grocery-categorizer:f9d9562) is a multi-stage python:3.11-slim build that ships
# an old CPython (3.11.15: CVE-2026-115557, CVE-2026-19445); /usr/local/bin there is the
# builder's, so os-update/Dockerfile can't replace the interpreter. This copies the app and
# its site-packages (pure-Python + manylinux wheels, ABI-stable across 3.11.x) onto a fresh
# base of the same Debian release. Drop it once upstream publishes a rebuilt tag.
ARG BASE
ARG PYTHON_BASE=python:3.11-slim
FROM ${BASE} AS upstream

FROM ${PYTHON_BASE}
ARG PY_UPGRADE=
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/* \
 && groupadd -g 1000 appuser && useradd -u 1000 -g 1000 -m appuser
COPY --from=upstream /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=upstream --chown=appuser:appuser /app /app
RUN [ -z "$PY_UPGRADE" ] || pip install --no-cache-dir -U $PY_UPGRADE
ENV OMP_NUM_THREADS=4
WORKDIR /app
USER appuser
EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=10s --start-period=20s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')" || exit 1
CMD ["python", "server.py", "--host", "0.0.0.0", "--port", "8000"]
