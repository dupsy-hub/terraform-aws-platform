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

// TestEcsService checks that the containers serve the nginx page through the
// load balancer and that the service keeps 2 tasks running.
func TestEcsService(t *testing.T) {
	t.Parallel()

	opts := exampleOptions(t, "ecs-service", uniqueName())

	defer terraform.Destroy(t, opts)
	terraform.InitAndApply(t, opts)

	url := terraform.Output(t, opts, "url")
	cluster := terraform.Output(t, opts, "cluster_name")

	// Tasks need to pull the image and pass 2 health checks: try every 10
	// seconds for up to 10 minutes.
	http_helper.HttpGetWithRetryWithCustomValidation(t, url, nil, 60, 10*time.Second,
		func(status int, body string) bool {
			return status == 200 && strings.Contains(body, "Welcome to nginx")
		},
	)

	// The service has the same name as the cluster.
	retry.DoWithRetry(t, "2 tasks running", 30, 10*time.Second, func() (string, error) {
		service := aws.GetEcsService(t, region, cluster, cluster)
		if service.RunningCount != 2 {
			return "", fmt.Errorf("want 2 running tasks, have %d", service.RunningCount)
		}
		return "", nil
	})
}
