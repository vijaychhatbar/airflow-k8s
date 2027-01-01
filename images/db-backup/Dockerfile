FROM alpine:3.23
# The version of the client must match the database i.e PostgreSQL 16
RUN apk add --no-cache postgresql16-client age rclone
COPY --chmod=755 backup.sh /usr/local/bin/backup.sh
# Tells rclone what "r2:" means. Address and keys come from Kubernetes
ENV RCLONE_CONFIG="" \
    RCLONE_CONFIG_R2_TYPE=s3 \
    RCLONE_CONFIG_R2_PROVIDER=Cloudflare \
    RCLONE_CONFIG_R2_NO_CHECK_BUCKET=true
USER 1000
ENTRYPOINT ["backup.sh"]
