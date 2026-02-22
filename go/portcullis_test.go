package portcullis

import "testing"

func TestGetPort(t *testing.T) {
	tests := []struct {
		dir  string
		want int
	}{
		{"", 9865},
		{"/", 5905},
		{"/tmp", 3897},
		{"/home/user/project", 6709},
		{"/home/user/api", 5852},
		{"/home/user/web", 5471},
		{"/app", 6125},
		{"/workspace/frontend", 9080},
		{"/workspace/backend", 3097},
	}
	for _, tt := range tests {
		got := GetPort(tt.dir)
		if got != tt.want {
			t.Errorf("GetPort(%q) = %d, want %d", tt.dir, got, tt.want)
		}
	}
}

func TestGetPortWithRange(t *testing.T) {
	got := GetPortWithRange("/tmp", 4000, 4999)
	if got != 4897 {
		t.Errorf("GetPortWithRange(/tmp, 4000, 4999) = %d, want 4897", got)
	}
}
