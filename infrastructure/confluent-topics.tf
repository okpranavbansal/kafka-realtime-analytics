resource "confluent_kafka_topic" "clickstream" {
  kafka_cluster {
    id = confluent_kafka_cluster.analytics.id
  }

  topic_name       = "${var.environment}.user.clickstream"
  partitions_count = var.environment == "prd" ? 12 : 3

  config = {
    "cleanup.policy"         = "delete"
    "delete.retention.ms"    = "86400000"
    "max.message.bytes"      = "1048576"    # 1MB — clickstream events are small
    "min.insync.replicas"    = "2"
    "retention.bytes"        = "-1"
    "retention.ms"           = "604800000"  # 7 days
    "segment.bytes"          = "104857600"
    "message.timestamp.type" = "CreateTime"
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "confluent_kafka_topic" "clickstream_dlq" {
  kafka_cluster {
    id = confluent_kafka_cluster.analytics.id
  }

  topic_name       = "${var.environment}.user.clickstream.dlq"
  partitions_count = 1

  config = {
    "cleanup.policy" = "delete"
    "retention.ms"   = "2592000000"  # 30 days for dead letters
  }

  lifecycle {
    prevent_destroy = true
  }
}
