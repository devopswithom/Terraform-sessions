provider "aws" {
    region = "us-east-1"
}



resource "aws_instance" "server" {
  for_each = var.servers

  ami           = "ami-0d97d7f07b25dd693"
  instance_type = each.value

  tags = {
    Name = each.key
    Role = each.key
  }
}

variable "servers" {
  type = map(string)
  default = {
    web = "t3.micro"
    db  = "t3.micro"
  }
}