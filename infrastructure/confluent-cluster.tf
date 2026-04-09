terraform {
  required_providers {
    confluent = {
      source  = "confluentinc/confluent"
      version = "~> 1.0"
    }
  }
}

resource "confluent_environment" "analytics" {
  display_name = "${var.environment}-analytics"
}

# Standard cluster — upgrade to Dedicated for > 250 MB/s throughput
resource "confluent_kafka_cluster" "analytics" {
  display_name = "${var.environment}-analytics-kafka"
  cloud        = "AWS"
  region       = var.aws_region
  availability = var.environment == "prd" ? "MULTI_ZONE" : "SINGLE_ZONE"

  standard {}

  environment {
    id = confluent_environment.analytics.id
  }

  lifecycle {
    prevent_destroy = true
  }
}

variable "environment" {
  type    = string
  default = "prd"
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-1"
}
