FROM alpine:3.17.0

# Install packages
RUN apk add --no-cache git docker-cli nodejs npm bash curl python3 openssh jq py3-pip sed rsync \
    docker docker-cli-compose tree tar

# Create home directory for jenkins
RUN mkdir -p /home/jenkins \
 && chmod -R 777 /home/jenkins

# Add Dummy users for tools like scp and ssh
RUN adduser -u 1001 -D srtadmin
RUN adduser -u 1002 -D jenkins

RUN pip install --ignore-installed pipenv
RUN pip install envcat

CMD /bin/bash