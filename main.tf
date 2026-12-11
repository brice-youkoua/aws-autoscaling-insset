### Provider definition

provider "aws" {
  region = "${var.aws_region}"
}

### Module Main

module "discovery" {
  source              = "github.com/Lowess/terraform-aws-discovery"
  aws_region          = var.aws_region
  vpc_name            = "insset-ccm"
  ec2_ami_names       = ["web-image-v1"]
}



data "aws_subnets" "public" {
  filter {
    name   = "vpc-id"
    values = [module.discovery.vpc_id]
  }

  tags = {
    Tier = "public"
  }
}