# Implemente, em sequência, os dois trechos deste arquivo no roteiro:
# 1. locals e aws_route53_record.certificate_validation (CNAMEs do ACM).
# 2. aws_acm_certificate_validation.this (espera pela emissão).
# A distribuição só poderá usar o certificado após a validação.
locals {
  certificate_records = {
    for option in aws_acm_certificate.this.domain_validation_options : option.domain_name => {
      name   = option.resource_record_name
      type   = option.resource_record_type
      record = option.resource_record_value
    }
  }
}

resource "aws_route53_record" "certificate_validation" {
  for_each = toset([var.frontend_domain])
  zone_id  = data.aws_route53_zone.this.zone_id
  name     = local.certificate_records[each.key].name
  type     = local.certificate_records[each.key].type
  ttl      = 60
  records  = [local.certificate_records[each.key].record]
}

resource "aws_acm_certificate_validation" "this" {
  certificate_arn         = aws_acm_certificate.this.arn
  validation_record_fqdns = [for record in aws_route53_record.certificate_validation : record.fqdn]
}
