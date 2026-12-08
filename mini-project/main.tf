provider "aws" {
    region = var.region
}
 
resource "aws_vpc" "my-vpc" {
    cidr_block = var.cidr
    tags  = {
        Name = var.tags
    }
}
 
data "aws_availability_zones" "available" {
      state = "available"
}
 
resource "aws_subnet" "public-subnet" {
    vpc_id =  aws_vpc.my-vpc.id
    cidr_block =  var.public_subnet_cidr
    availability_zone  = data.aws_availability_zones.available.names[0]  
    map_public_ip_on_launch = true
    tags = {
        Name =  "public-subnet-${var.tags}"
        
    }
}
 
resource "aws_subnet" "public-subnet_2" {
    vpc_id =  aws_vpc.my-vpc.id
    cidr_block =  var.public_subnet_2_cidr
    availability_zone  = data.aws_availability_zones.available.names[1]  
    map_public_ip_on_launch = true
    tags = {
        Name =  "public-subnet-2-${var.tags}"
        
    }
}
 
resource "aws_subnet" "private_subnet" {
    vpc_id =aws_vpc.my-vpc.id
    cidr_block =  var.private_subnet_cidr
    tags  = {
        Name = "private-subnet-${var.tags}"
    }  
}
 
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.my-vpc.id
 
  tags = {
    Name = "my-igw-${var.tags}"
  }
}
 
resource "aws_route_table" "public_rt" {
    vpc_id =  aws_vpc.my-vpc.id
 
    route {
        cidr_block =  "0.0.0.0/0"
        gateway_id =  aws_internet_gateway.igw.id
 
    }
 
    tags = {
        Name = "public-rt-${var.tags}"
 
    }
  
}
 
resource "aws_route_table" "private_rt" {
     vpc_id = aws_vpc.my-vpc.id
 
     tags = {
        Name = "private_rt-${var.tags}"
     }
 
}
 
resource "aws_route_table_association" "public_assoc" {
   subnet_id =  aws_subnet.public-subnet.id
   route_table_id =  aws_route_table.public_rt.id
  
}
 
resource "aws_route_table_association" "public_assoc_2" {
    subnet_id =  aws_subnet.public-subnet_2.id
    route_table_id = aws_route_table.public_rt.id
  
}
 
 
resource "aws_route_table_association" "private_assoc" {
    subnet_id =  aws_subnet.private_subnet.id
    route_table_id = aws_route_table.private_rt.id
}
 
 
 
resource "aws_security_group" "alb_sg" {
  name   = "alb-sg"
  vpc_id = aws_vpc.my-vpc.id
 
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
 
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
 
  tags = {
    Name = "alb-sg-${var.tags}"
  }
}
 
 
resource "aws_security_group" "web_sg" {
  name   = "web-sg"
  vpc_id = aws_vpc.my-vpc.id
 
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }
 
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }
 
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
 
  tags = {
    Name = "web-sg-${var.tags}"
  }
}
 
 
 
resource "aws_key_pair" "my_key" {
  key_name   = "my-terraform-key"
  public_key = file(var.public_key_path)
}
 
resource "aws_launch_template" "web_lt" {
    name_prefix =  "web-lt"
    image_id    = var.ami
    instance_type = var.instance_type 
    key_name      = aws_key_pair.my_key.key_name
    vpc_security_group_ids = [aws_security_group.web_sg.id]   
 
 
user_data = base64encode(<<-EOT
    #!/bin/bash
    if command -v apt-get >/dev/null 2>&1; then
      apt-get update -y
      apt-get install -y apache2
      systemctl enable --now apache2
    else
      yum install -y httpd
      systemctl enable --now httpd
    fi
    echo "<h1>Hello from $(hostname -f)</h1>" > /var/www/html/index.html
  EOT
  )
 
  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "asg-web-${var.tags}"
    }
  }
}


resource "aws_lb" "my_alb" {
  name               = "test-lb-tf"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = [aws_subnet.public-subnet.id, aws_subnet.public-subnet_2.id]


  enable_deletion_protection = false

    tags = {
      Name = "my-alb-${var.tags}"
    }
}

resource "aws_lb_target_group" "my_tg" {
  name     = "my-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.my-vpc.id

  health_check {
    path    = "/"
    matcher = "200"
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.my_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.my_tg.arn
  }
}

resource "aws_autoscaling_group" "my_asg" {
  name                = "my-asg"
  min_size            = 2
  max_size            = 2
  desired_capacity    = 2
  vpc_zone_identifier = [aws_subnet.public-subnet.id, aws_subnet.public-subnet_2.id]
  target_group_arns   = [aws_lb_target_group.my_tg.arn]

  health_check_type         = "ELB"
  health_check_grace_period = 120

  launch_template {
    id      = aws_launch_template.web_lt.id
    version = "$Latest"
  }
}

output "alb_url" {
  value = "http://${aws_lb.my_alb.dns_name}"
  
  }








 
 






















