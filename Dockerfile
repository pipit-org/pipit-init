# Todo Pipit en un solo contenedor, con el código traído de GitHub.
#   podman build -t pipit .
FROM docker.io/library/golang:1.27.4-alpine3.24 AS build
ENV CGO_ENABLED=0 GOTOOLCHAIN=local
RUN apk add --no-cache git
RUN for s in shards api balancer client; do \
		git clone --depth 1 https://github.com/pipit-org/pipit-$s.git /src/$s \
		&& (cd /src/$s && go build -trimpath -o /out/pipit-$s .) || exit 1; \
	done

FROM docker.io/library/alpine:3.24
# bash: el wait -n del sh de Alpine no vuelve hasta que terminan todos los procesos
RUN apk add --no-cache bash && adduser -D -H pipit && install -d -o pipit -g pipit /data
COPY --from=build /out/ /usr/local/bin/
COPY --chmod=755 start.sh /usr/local/bin/pipit-start
USER pipit
VOLUME /data
EXPOSE 3000 8080
CMD ["pipit-start"]
