#security group for ALB

resource "aws_security_group" "asg-sg" {
  name        = "${var.app_name}-asg"
  description = "Security group for ASG"
  vpc_id      = module.discovery.vpc_id 

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

#security group rule for EC2 instances
resource "aws_security_group_rule" "sg-rule-asg" {
  type              = "ingress"
  from_port         = 8080
  to_port           = 8080
  protocol          = "tcp"
  source_security_group_id = aws_security_group.alb-sg.id
  security_group_id = aws_security_group.asg-sg.id
}

resource "aws_security_group_rule" "sg-rule-asg-netdata" {
  type              = "ingress"
  from_port         = 19999
  to_port           = 19999
  protocol          = "tcp"
  source_security_group_id = aws_security_group.alb-sg.id
  security_group_id = aws_security_group.asg-sg.id
}



resource "aws_launch_template" "launch-template" {

  name = "${var.app_name}-lt-${formatdate("YYYYMMDD-hhmmss", timestamp())}"

  capacity_reservation_specification {
    capacity_reservation_preference = "open"
  }

  disable_api_stop        = false
  disable_api_termination = false

  #image_id = module.discovery.images_json.web-app
  image_id = var.image_id
  instance_initiated_shutdown_behavior = "terminate"
  instance_type                        = "t2.micro"

  monitoring {
    enabled = true
  }
  
  key_name = "vockey"

  network_interfaces {
    associate_public_ip_address = true

    security_groups = [
      aws_security_group.asg-sg.id
    ]
  }

  placement {
    availability_zone = "${var.aws_region}a"
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "test"
    }
  }
}






resource "aws_autoscaling_group" "asg" {

  name                = "${var.app_name}-asg"

  min_size            = 1
  #desired_capacity    = 1
  max_size            = 3

  health_check_type         = "EC2"
  health_check_grace_period = 300

  force_delete = true

  # Subnets du VPC
  vpc_zone_identifier = data.aws_subnets.public.ids

  # Launch Template
  launch_template {
    id      = aws_launch_template.launch-template.id
    version = "$Latest"
  }

  
  # Instance tags
  tag {
    key                 = "Name"
    value               = "${var.app_name}-instance-${formatdate("YYYYMMDD-hhmmss", timestamp())}"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

    target_group_arns = [
      aws_lb_target_group.asg-tg.arn,
      aws_lb_target_group.netdata-tg.arn,
    ]
    lifecycle {
      ignore_changes = [
        desired_capacity
      ]
    }
}

## Scaling policies (scale out / scale in)

# +1 instance
resource "aws_autoscaling_policy" "scale-out" {
  name                   = "${var.app_name}-scale-out"
  autoscaling_group_name = aws_autoscaling_group.asg.name
  policy_type            = "SimpleScaling"
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1
  cooldown               = 60
}

# -1 instance (scale in)
resource "aws_autoscaling_policy" "scale-in" {
  name                   = "${var.app_name}-scale-in"
  autoscaling_group_name = aws_autoscaling_group.asg.name
  policy_type            = "SimpleScaling"
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1
  cooldown               = 60
}

### metric alarms for scaling policies


# CPU >= 30% -> scale out
resource "aws_cloudwatch_metric_alarm" "cpu-high" {
  alarm_name          = "${var.app_name}-cpu-high"
  alarm_description   = "Average CPU >= 30% : add 1 instance"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 2
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 30

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.asg.name
  }

  alarm_actions = [aws_autoscaling_policy.scale-out.arn]
}

# CPU < 10% -> scale in
resource "aws_cloudwatch_metric_alarm" "cpu-low" {
  alarm_name          = "${var.app_name}-cpu-low"
  alarm_description   = "Average CPU < 10% : remove 1 instance"
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 2
  comparison_operator = "LessThanThreshold"
  threshold           = 10

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.asg.name
  }

  alarm_actions = [aws_autoscaling_policy.scale-in.arn]
}



