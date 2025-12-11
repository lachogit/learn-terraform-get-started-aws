provider "aws" {
  # Region wurde auf eu-central-1 korrigiert
  region = "eu-central-1" 
}

data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  owners = ["099720109477"] # Canonical
}

# 1. EC2-Instanz (bereits deployed)
resource "aws_instance" "app_server" {
  ami           = data.aws_ami.ubuntu.id
  instance_type  = "t3.micro"
  
  # Verknüpfung zur Security Group wird später hinzugefügt (siehe unten)

  tags = {
    Name = "learn-terraform"
  }
}

# 2. Security Group (Web-Server und RDS-Zugriff)
resource "aws_security_group" "web_sg" {
  name        = "web_server_security_group"
  description = "Allow inbound traffic on port 22 and outbound all"
  
  # VPC ID wird automatisch erkannt, da kein VPC-ID Argument gesetzt ist

  # Eingehender SSH-Zugriff (Port 22)
  ingress {
    description = "SSH from internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }
  
  # Eingehender MySQL/RDS-Zugriff (Port 3306)
  ingress {
    description = "Allow DB connection from the web server"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    # Quelle ist die eigene Security Group (Self-Referencing)
    self        = true 
  }

  # Ausgehender Traffic (wird für Updates, RDS-Verbindung etc. benötigt)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # Alle Protokolle
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = {
    Name = "web-sg"
  }
}


# 3. RDS-Datenbank
resource "aws_db_instance" "app_db" {
  allocated_storage    = 20
  storage_type         = "gp2"
  engine               = "mysql"
  engine_version       = "8.0" 
  instance_class         = "db.t3.micro"
  # Qualifiziert für Free Tier
  db_name              = "mydb"
  username             = "admin"
  password             = "Mustoman010673#sql" # <--- HIER ÄNDERN!!!
  
  # Verknüpfung der DB mit der Security Group
  vpc_security_group_ids = [aws_security_group.web_sg.id] 
  
  skip_final_snapshot  = true 
  publicly_accessible  = false # Best Practice: Datenbanken nicht öffentlich zugänglich machen

  tags = {
    Name = "app-db"
  }
}