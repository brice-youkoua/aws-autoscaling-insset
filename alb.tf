
#security group for ALB


resource "aws_security_group" "alb-sg" {
  name        = "${var.app_name}-alb"
  description = "Security group for ALB"
  vpc_id      = module.discovery.vpc_id 

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

#security group rule for EC2 instances
resource "aws_security_group_rule" "sg-rule-alb" {
  type              = "ingress"
  from_port         = 80
  to_port           = 80
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.alb-sg.id
}

resource "aws_security_group_rule" "sg-rule-alb-netdata" {
  type              = "ingress"
  from_port         = 8080
  to_port           = 8080
  protocol          = "tcp"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.alb-sg.id
}




#### ALB
resource "aws_lb" "alb" {
  name               = "${var.app_name}-alb-private"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb-sg.id]
  subnets            = data.aws_subnets.public.ids
  
  enable_deletion_protection = false

  tags = {
    Environment = "development"
  }
}

## ALB Target Group
resource "aws_lb_target_group" "asg-tg" {
  name     = "${var.app_name}-${var.protocol}"
  port     = 8080
  protocol = "${var.protocol}"
  vpc_id   = module.discovery.vpc_id

  health_check {
    path    = "/"
    matcher = "200-399"
  }
}

## ALB Target Group Netdata
resource "aws_lb_target_group" "netdata-tg" {
  name     = "${var.app_name}-netdata"
  port     = 19999
  protocol = "${var.protocol}"
  vpc_id   = module.discovery.vpc_id

  health_check {
    path    = "/"
    matcher = "200-399"
  }
}

## ALB Listener Netdata (8080 -> netdata 19999)
resource "aws_lb_listener" "netdata" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 8080
  protocol          = "${var.protocol}"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.netdata-tg.arn
  }
}

## ALB Listener
resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "80"
  protocol          = "${var.protocol}"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.asg-tg.arn
  }
}



