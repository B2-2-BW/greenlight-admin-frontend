# ---------- 1. headers-more 동적 모듈 빌드 ----------
FROM nginx:1.30.7-alpine AS builder

ARG NGINX_VERSION=1.30.7
ARG HEADERS_MORE_VERSION=0.37   # 최신 태그는 GitHub에서 확인

RUN apk add --no-cache build-base curl linux-headers \
      pcre2-dev zlib-dev openssl-dev

RUN curl -fsSL https://nginx.org/download/nginx-${NGINX_VERSION}.tar.gz | tar xz \
 && curl -fsSL https://github.com/openresty/headers-more-nginx-module/archive/refs/tags/v${HEADERS_MORE_VERSION}.tar.gz | tar xz \
 && cd nginx-${NGINX_VERSION} \
 && ./configure --with-compat \
      --add-dynamic-module=../headers-more-nginx-module-${HEADERS_MORE_VERSION} \
 && make modules

# ---------- 2. 최종 이미지 ----------
FROM nginx:1.30.7-alpine

# 모듈 복사 + 메인 nginx.conf 최상단에 load_module 추가
COPY --from=builder /nginx-1.30.7/objs/ngx_http_headers_more_filter_module.so /etc/nginx/modules/
RUN sed -i '1i load_module modules/ngx_http_headers_more_filter_module.so;' /etc/nginx/nginx.conf

# 기본 html(index.html, 50x.html 등) 제거 후 빌드 결과물 복사
RUN rm -rf /usr/share/nginx/html/*
COPY dist/ /usr/share/nginx/html
COPY err.html /usr/share/nginx/html/err.html

COPY nginx.conf /etc/nginx/conf.d/default.conf

CMD ["nginx", "-g", "daemon off;"]