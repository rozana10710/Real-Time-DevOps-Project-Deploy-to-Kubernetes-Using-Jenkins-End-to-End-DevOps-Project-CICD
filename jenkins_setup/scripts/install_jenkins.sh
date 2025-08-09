#!/bin/bash
set -e

# Change hostname to MASTER
hostnamectl set-hostname MASTER
echo "MASTER" >> /etc/hosts

# Update packages
apt-get update -y

# Install dependencies (Java 17 instead of Java 11)
apt-get install -y openjdk-17-jdk wget gnupg git curl

# Ensure Java 17 is default
update-alternatives --install /usr/bin/java java /usr/lib/jvm/java-17-openjdk-amd64/bin/java 1
update-alternatives --set java /usr/lib/jvm/java-17-openjdk-amd64/bin/java

# Add Jenkins repository and key (modern way)
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key | tee /usr/share/keyrings/jenkins-keyring.asc > /dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" > /etc/apt/sources.list.d/jenkins.list

# Install Jenkins
apt-get update -y
apt-get install -y jenkins

# Force Jenkins to use Java 17
sed -i -E "s|#?JAVA_HOME=.*|JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64|" /etc/default/jenkins

# Enable and start Jenkins service
systemctl daemon-reload
systemctl enable jenkins
systemctl start jenkins

# Wait until Jenkins is responding on port 8080
echo "Waiting for Jenkins to be ready..."
until curl -s http://localhost:8080/login > /dev/null; do
    sleep 10
done

# Wait a bit more for plugin manager readiness
sleep 20

# Install common plugins, including ssh-agent
JENKINS_CLI_JAR=/var/cache/jenkins/war/WEB-INF/jenkins-cli.jar
JENKINS_URL=http://localhost:8080
ADMIN_PASSWORD=$(cat /var/lib/jenkins/secrets/initialAdminPassword)

install_plugin() {
    java -jar $JENKINS_CLI_JAR -s $JENKINS_URL -auth admin:$ADMIN_PASSWORD install-plugin "$1" -deploy
}

install_plugin git
install_plugin workflow-aggregator
install_plugin blueocean
install_plugin ssh-agent
install_plugin pipeline-stage-view

# Restart Jenkins after plugin installation
java -jar $JENKINS_CLI_JAR -s $JENKINS_URL -auth admin:$ADMIN_PASSWORD safe-restart
