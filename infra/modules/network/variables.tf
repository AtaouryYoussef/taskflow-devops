variable "name" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "dns_label" { type = string }
variable "open_ports" { type = map(number) }
variable "tags" { type = map(string) }
