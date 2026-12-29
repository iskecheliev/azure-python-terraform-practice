# ---------- Stage 1: builder (installs the packages, is thrown away) ----------
FROM python:3.14-slim AS builder

# A virtual environment = one folder that holds all installed packages
RUN python -m venv /opt/venv
# Put the venv first in PATH, so "pip" and "python" mean the venv's copies
ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && pip uninstall -y pip


# ---------- Stage 2: runtime (the image you ship) ----------
FROM python:3.14-slim

ENV PYTHONUNBUFFERED=1
# The runtime stage needs the same PATH, or "python" would not find the packages
ENV PATH="/opt/venv/bin:$PATH"

WORKDIR /app
# The app never needs pip, so remove the base image's copy
RUN pip uninstall -y pip
# Create an unprivileged user: no password, fixed user ID
RUN useradd --create-home --uid 10001 appuser

# Take ONLY the finished venv from the builder stage
COPY --from=builder /opt/venv/ /opt/venv/

# Now copy the code
COPY consumer.py .
# Read-only for everyone except root (the older builder has no COPY --chmod)
RUN chmod 644 consumer.py

# Run as the unprivileged user
USER appuser

CMD ["python", "consumer.py"]