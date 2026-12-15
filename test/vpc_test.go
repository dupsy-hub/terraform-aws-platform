package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/aws"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestVpc checks the network: 2 public and 2 private subnets, where only the
// public ones route to the internet, and one NAT gateway for the private ones.
func TestVpc(t *testing.T) {
	t.Parallel()

	opts := exampleOptions(t, "vpc", uniqueName())

	// Destroy runs at the end even when a check below fails.
	defer terraform.Destroy(t, opts)
	terraform.InitAndApply(t, opts)

	public := terraform.OutputList(t, opts, "public_subnet_ids")
	private := terraform.OutputList(t, opts, "private_subnet_ids")
	require.Len(t, public, 2, "one public subnet per availability zone")
	require.Len(t, private, 2, "one private subnet per availability zone")

	for _, id := range public {
		assert.True(t, aws.IsPublicSubnet(t, id, region), "subnet %s should route to the internet gateway", id)
	}
	for _, id := range private {
		assert.False(t, aws.IsPublicSubnet(t, id, region), "subnet %s should not route to the internet gateway", id)
	}

	assert.Len(t, terraform.OutputList(t, opts, "nat_public_ips"), 1, "the example uses a single NAT gateway")
}
