# Base image: the official Python image, "slim" variant (smaller), same version as your Mac
FROM python:3.14-slim

# Print output immediately instead of buffering it (otherwise `docker logs` can look empty)
ENV PYTHONUNBUFFERED=1

# All following commands run in this folder inside the image (it is created if missing)
WORKDIR /app

#Create an unprivileged user: no password, fixed userID
RUN useradd --create-home --uid 10001 appuser

# Copy ONLY the requirements first, then install them
COPY --chmod=644 requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Now copy the code
COPY  --chmod=644 consumer.py .

#User account 
USER appuser

# The command the container runs when it starts
CMD ["python", "consumer.py"]