FROM node:18-bullseye-slim AS frontend-build

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY . ./
RUN npm run build


FROM python:3.11-slim AS runtime

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY backend/requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

COPY . /app/MLGutDB-main
COPY --from=frontend-build /app/dist /app/MLGutDB-main/dist

RUN chmod +x /app/MLGutDB-main/docker/entrypoint.sh

EXPOSE 5001

CMD ["/app/MLGutDB-main/docker/entrypoint.sh"]
