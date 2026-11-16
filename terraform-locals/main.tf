provider "aws" {
    region = "us-east-1"
}


locals {
    staging-env = "staging"
}
resource "aws_instance" "test-instance"{
       ami           =    "ami-0d97d7f07b25dd693"
       instance_type =    "t3.micro"
    #    subnet_id     = aws_subnet.test-subnet.id
        
      
       tags          =   {
           Name = "${local.staging-env}-env-instance-tag"
       }
}

# resource "aws_vpc" "test_vpc" {
#      cidr_block =  "10.0.0.0/16"

#      tags = {
#           Name = "${local.staging-env}-vpc-tag"
#      }

# }

# resource "aws_subnet"  "test-subnet" {
#   vpc_id     = aws_vpc.test_vpc.id
#   cidr_block = "10.0.1.0/24"

#   tags = {
#     Name = "${local.staging-env}-subnet-tag"
#   }
# }

# Terraform output variable


output "instance_ip" {
    value = aws_instance.test-instance.public_ip
}















