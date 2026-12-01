data "aws_ami" "ubuntu" {
  most_recent = true
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  owners = ["099720109477"] # Canonical
}

resource "aws_instance" "sara_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.sara_subnet.id
  vpc_security_group_ids      = [aws_security_group.sara_sg.id]
  key_name                    = var.key_pair_name
  associate_public_ip_address = true

  user_data = <<-EOF
              #!/bin/bash
              set -e
              apt-get update -y
              apt-get install -y apt-transport-https ca-certificates curl software-properties-common git

              # Instalar Docker oficial
              curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
              echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list
              apt-get update -y
              apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
              usermod -aG docker ubuntu

              # Preparar punto de montaje para el volumen EBS
              MOUNT_DIR="${var.data_mount_point}"
              mkdir -p "$MOUNT_DIR"

              # Detectar dispositivo NVMe adicional (instancias Nitro t3) o xvdf
              DEVICE=""
              for dev in /dev/nvme1n1 /dev/xvdf; do
                if [ -b "$dev" ]; then
                  DEVICE="$dev"
                  break
                fi
              done

              if [ -n "$DEVICE" ]; then
                # Formatear solo si aún no tiene filesystem
                if ! blkid "$DEVICE" >/dev/null 2>&1; then
                  mkfs.ext4 -F "$DEVICE"
                fi
                UUID=$(blkid -s UUID -o value "$DEVICE")
                if ! grep -q "$UUID" /etc/fstab; then
                  echo "UUID=$UUID $MOUNT_DIR ext4 defaults,nofail 0 2" >> /etc/fstab
                fi
                mount -a
              fi

              # Subdirectorios dedicados para persistencia de bases de datos
              mkdir -p "$MOUNT_DIR/postgres" "$MOUNT_DIR/neo4j/data" "$MOUNT_DIR/neo4j/logs"
              chown -R 1000:1000 "$MOUNT_DIR"
              EOF

  tags = {
    Name = var.server_name
  }
}

resource "aws_ebs_volume" "sara_data_volume" {
  availability_zone = aws_instance.sara_server.availability_zone
  size              = var.data_volume_size_gb
  type              = "gp3"
  encrypted         = true

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name = "${var.server_name}-data-ebs"
  }
}

resource "aws_volume_attachment" "sara_data_attachment" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.sara_data_volume.id
  instance_id = aws_instance.sara_server.id
}
