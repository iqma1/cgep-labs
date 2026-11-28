# CGE-P Labs: GRC Engineering Portfolio


## Labs 
| Lab | What I built | NIST 800-53 controls |
|---|---|---|
| [2.3](terraform/primitives/compliant-s3/) | Compliant S3 bucket with access logging | SC-28, AC-3, CM-6, AU-3, AU-6 |


## Lab 2.3 - Building My First Compliant Resource (AWS S3)


**Evidence folder:** captured proof, each lab has its own folder
- plan.json: what terraform's intent was before "terraform apply" was run
- state.json: what terraform built; captured after "terraform apply" was run

**Scripts Folder**: shared scripts, to be used in future labs

**Terraform folder**: all infrastructure as code
- /modules = reusable modules, can be used for future labs
- /primitives = standalone units I deploy directly; aka, each folder under this can work on its own; this lab lives under /primitives/compliant-s3

**/compliant-s3**:
- main.tf: defines providers and all resources needed
- variables.tf: defines inputs and rules they need to pass
- outputs.tf: reports ARNs, bucket names and encryption algorithm after the build

**NIST 800-53 Controls Supported:**
- SC-28 (Protection of information at rest): I created both buckets with AES-256 encryption enabled
- AC-3 (Enforcing access): both buckets are blocked from public view.
- CM-6 (Configuration settings): standard tags enabled on all buckets, and versioning is enabled on data bucket only
- AU-3 (Content of audit records): logs who accesses the data bucket: who, what, and when
- AU-6: (Audit record review, analysis, and reporting): logs are added to a separate bucket, available for review