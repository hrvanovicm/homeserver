cd ~

# Update
sudo dnf update

# Docker Install
sudo dnf remove docker  docker-client docker-client-latest docker-common docker-latest docker-latest-logrotate  docker-logrotate docker-selinux docker-engine-selinux docker-engine
sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
sudo dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Docker Post Install
sudo systemctl enable --now docker
sudo groupadd docker
sudo usermod -aG docker $USER

# For Docker
logout

# Load .env
export $(grep -v '^#' .env | xargs)

# If needed, root and home on same partition
sudo lvextend -l +100%FREE /dev/mapper/fedora-root
sudo xfs_growfs /

# Install Nvidia drivers for GT-1030
sudo dnf install https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
                 https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
sudo dnf update -y
sudo dnf install kernel-devel kernel-headers gcc make elfutils-libelf-devel akmods
sudo dnf install akmod-nvidia xorg-x11-drv-nvidia-cuda
sudo akmods --force
sudo modinfo -F version nvidia

# Install Ollama
sudo curl -fsSL https://ollama.com/install.sh | sh
sudo ollama pull qwen2.5-coder:1.5b

# Create SSL
sudo dnf install mkcert nss-tools
mkcert -install
mkdir -p certs
mkcert -cert-file /home/$USER/HomeServer/assets/homeserver.crt -key-file /home/$USER/HomeServer/assets/nextcloud.key $HOST localhost 127.0.0.1 web onlyoffice


docker exec -u www-data -it hs_nextcloud php occ config:system:set overwriteprotocol --value="https"
docker exec -u www-data -it hs_nextcloud php occ config:system:set overwritehost --value=$HOST
docker exec -u www-data -it hs_nextcloud php occ config:system:set trusted_domains 0 --value=$HOST
docker exec -u www-data -it hs_nextcloud php occ config:system:set trusted_domains 1 --value="web"

# Set Maintenance Window (e.g., 01:00 AM UTC):
docker exec -u www-data -it hs_nextcloud php occ config:system:set maintenance_window_start --value=1

# Mimetype migrations available
docker exec -u www-data -it hs_nextcloud php occ maintenance:repair --include-expensive

# Install OnlyOffice
docker exec -u www-data -it hs_nextcloud php occ app:install onlyoffice
docker exec -u www-data -it hs_nextcloud php occ config:app:set onlyoffice DocumentServerUrl --value="https://{$HOST}/onlyoffice/"
docker exec -u www-data -it hs_nextcloud php occ config:app:set onlyoffice DocumentServerInternalUrl --value="http://onlyoffice/"
docker exec -u www-data -it hs_nextcloud php occ config:app:set onlyoffice StorageUrl --value="https://web/"
docker exec -u www-data -it hs_nextcloud php occ config:system:set onlyoffice_jwt_secret --value=$ONLYOFFICE_JWT_SECRET


# Install Rezognize
docker exec --user www-data hs_nextcloud php occ app:install recognize
docker restart hs_nextcloud
docker exec --user www-data hs_nextcloud php occ app:enable recognize
docker exec --user www-data hs_nextcloud php occ recognize:download-models
