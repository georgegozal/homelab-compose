# Subpath /it-tools/ — upstream image is built for /. Set BASE_URL at build time (vite.config.ts).
FROM node:lts-alpine AS build-stage
ARG BASE_URL=/it-tools/
ARG IT_TOOLS_GIT_REF=main
ENV BASE_URL=${BASE_URL}
ENV CI=true
ENV NPM_CONFIG_LOGLEVEL=warn
RUN apk add --no-cache git
WORKDIR /app
RUN git clone --depth 1 --branch "${IT_TOOLS_GIT_REF}" https://github.com/corentinth/it-tools.git .
RUN npm install -g pnpm && pnpm i --frozen-lockfile && pnpm build

FROM nginx:stable-alpine AS production-stage
COPY --from=build-stage /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
