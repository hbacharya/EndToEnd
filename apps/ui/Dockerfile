# Base images are pinned by digest so the same source always builds on the same base.
FROM node:26-alpine@sha256:6bd9ab43c0ec0190ca7b2d193906cb8b7edf6e7f4afa43ddeccd6452710bffb5 AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

# VITE_API_BASE_URL is deliberately not set: the app calls the API with relative
# URLs, so one image works in every environment.
COPY . .
RUN npm run build

FROM nginx:stable-alpine-slim@sha256:e9eaa7298465eab06d618c51556fdcf3fb5061f9ff40bd28ee898fbd7ee7f900 AS runtime
# Pick up OS security fixes published since the base image was built. The result is
# still one immutable image, built once and promoted unchanged.
RUN apk upgrade --no-cache && rm /etc/nginx/conf.d/default.conf
COPY nginx.conf /etc/nginx/nginx.conf
COPY --from=build /app/dist /usr/share/nginx/html
# Numeric UID of the image's nginx user, which Kubernetes needs to verify runAsNonRoot.
USER 101
EXPOSE 8080
