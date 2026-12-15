// Package test holds Terratest tests. Each test applies one example from
// ../examples in real AWS, checks that it works, then destroys it.
//
// They create real resources and cost a few cents per run. Run them with
// "make test", or one at a time with "go test -v -run TestVpc ./...".
package test

import (
	"strings"
	"testing"

	"github.com/gruntwork-io/terratest/modules/random"
	"github.com/gruntwork-io/terratest/modules/terraform"
	test_structure "github.com/gruntwork-io/terratest/modules/test-structure"
)

const region = "us-east-1"

// uniqueName gives each test run its own names, such as "tt-x7k2ab", so runs
// never clash. The cleanup workflow only ever deletes resources whose
// ManagedBy tag is "terratest".
func uniqueName() string {
	return "tt-" + strings.ToLower(random.UniqueId())
}

// exampleOptions copies an example (and the modules it uses) to a temporary
// folder, so tests running at the same time do not share Terraform state,
// and labels everything it creates with ManagedBy = terratest.
func exampleOptions(t *testing.T, example string, name string) *terraform.Options {
	dir := test_structure.CopyTerraformFolderToTemp(t, "..", "examples/"+example)

	return terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: dir,
		Vars: map[string]interface{}{
			"region": region,
			"name":   name,
			"tags": map[string]string{
				"ManagedBy": "terratest",
				"TestName":  t.Name(),
			},
		},
		NoColor: true,
	})
}
