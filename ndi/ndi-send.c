// n00b-ndi-send: read raw BGRX frames from stdin and publish them as an NDI source.
//
//   wf-recorder ... -c rawvideo -x bgr0 -m rawvideo -f pipe:1 | n00b-ndi-send NAME W H FPS
//
// Build: cc -O2 -o n00b-ndi-send ndi-send.c -lndi
#include <Processing.NDI.Lib.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static volatile sig_atomic_t running = 1;
static void stop(int sig) { (void)sig; running = 0; }

static int read_full(unsigned char *buf, size_t len) {
    size_t got = 0;
    while (got < len && running) {
        ssize_t n = read(STDIN_FILENO, buf + got, len - got);
        if (n <= 0) return 0;
        got += (size_t)n;
    }
    return got == len;
}

int main(int argc, char **argv) {
    if (argc != 5) {
        fprintf(stderr, "usage: %s NAME WIDTH HEIGHT FPS < bgrx-frames\n", argv[0]);
        return 2;
    }
    const char *name = argv[1];
    int w = atoi(argv[2]), h = atoi(argv[3]), fps = atoi(argv[4]);
    if (w <= 0 || h <= 0 || fps <= 0) return 2;

    signal(SIGINT, stop);
    signal(SIGTERM, stop);
    signal(SIGPIPE, stop);

    if (!NDIlib_initialize()) {
        fprintf(stderr, "NDI init failed (CPU not supported?)\n");
        return 1;
    }

    NDIlib_send_create_t desc = { .p_ndi_name = name, .clock_video = false, .clock_audio = false };
    NDIlib_send_instance_t sender = NDIlib_send_create(&desc);
    if (!sender) {
        fprintf(stderr, "NDI sender could not be created\n");
        return 1;
    }

    size_t frame_size = (size_t)w * h * 4;
    // Two buffers: the async send keeps using a buffer until the next send call.
    unsigned char *buf[2] = { malloc(frame_size), malloc(frame_size) };
    if (!buf[0] || !buf[1]) return 1;

    NDIlib_video_frame_v2_t frame = {
        .xres = w, .yres = h,
        .FourCC = NDIlib_FourCC_type_BGRX,
        .frame_rate_N = fps * 1000, .frame_rate_D = 1000,
        .picture_aspect_ratio = (float)w / (float)h,
        .frame_format_type = NDIlib_frame_format_type_progressive,
        .timecode = NDIlib_send_timecode_synthesize,
        .line_stride_in_bytes = w * 4,
    };

    int cur = 0;
    while (running && read_full(buf[cur], frame_size)) {
        frame.p_data = buf[cur];
        NDIlib_send_send_video_async_v2(sender, &frame);
        cur ^= 1;
    }

    NDIlib_send_send_video_async_v2(sender, NULL);  // flush before freeing buffers
    NDIlib_send_destroy(sender);
    NDIlib_destroy();
    free(buf[0]);
    free(buf[1]);
    return 0;
}
