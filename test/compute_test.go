package test

import (
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/aws"
	http_helper "github.com/gruntwork-io/terratest/modules/http-helper"
	"github.com/gruntwork-io/terratest/modules/retry"
	"github.com/gruntwork-io/terratest/modules/terraform"
)

// TestCompute checks the whole path a visitor takes: load balancer to private
// servers. It passes when the page loads and both servers are in service.
func TestCompute(t *testing.T) {
	t.Parallel()

	opts := exampleOptions(t, "compute", uniqueName())

	defer terraform.Destroy(t, opts)
	terraform.InitAndApply(t, opts)

	url := terraform.Output(t, opts, "url")
	asgName := terraform.Output(t, opts, "autoscaling_group_name")

	// Servers take a few minutes to boot, install nginx and pass health
	// checks: try every 10 seconds for up to 10 minutes.
	http_helper.HttpGetWithRetryWithCustomValidation(t, url, nil, 60, 10*time.Second,
		func(status int, body string) bool {
			return status == 200 && strings.Contains(body, "Served by")
		},
	)

	retry.DoWithRetry(t, "2 servers in service", 30, 10*time.Second, func() (string, error) {
		capacity := aws.GetCapacityInfoForAsg(t, asgName, region)
		if capacity.CurrentCapacity != 2 {
			return "", fmt.Errorf("want 2 servers, have %d", capacity.CurrentCapacity)
		}
		return "", nil
	})
}
