#include "desktop_notices.h"

#include <memory>
#include <string>

namespace {
constexpr char kService[] = "org.freedesktop.Notifications";
constexpr char kPath[] = "/org/freedesktop/Notifications";

// Use the session bus already owned by GtkApplication. Unlike a shell command
// this provides the notification ID, click event and explicit withdrawal.
class DesktopNotices {
 public:
  explicit DesktopNotices(GDBusConnection* bus, FlMethodChannel* channel)
      : bus_(G_DBUS_CONNECTION(g_object_ref(bus))), channel_(channel) {
    subscription_ = g_dbus_connection_signal_subscribe(
        bus_, kService, kService, nullptr, kPath, nullptr,
        G_DBUS_SIGNAL_FLAGS_NONE, Signal, this, nullptr);
  }

  ~DesktopNotices() {
    g_dbus_connection_signal_unsubscribe(bus_, subscription_);
    Cancel();
    g_object_unref(bus_);
  }

  void Detach() { channel_ = nullptr; }

  void Cancel() {
    if (!id_) return;
    g_dbus_connection_call(bus_, kService, kPath, kService, "CloseNotification",
                           g_variant_new("(u)", id_), nullptr,
                           G_DBUS_CALL_FLAGS_NO_AUTO_START, 2000, nullptr,
                           nullptr, nullptr);
    id_ = 0;
    target_.clear();
  }

  // Dart serializes operations. Return only once the server has assigned an ID.
  void Show(const char* title, const char* body, const char* target,
            GAsyncReadyCallback callback, gpointer data) {
    target_ = target;
    const char* actions[] = {"default", "GektusClashX", nullptr};
    GVariantBuilder hints;
    g_variant_builder_init(&hints, G_VARIANT_TYPE_VARDICT);
    g_variant_builder_add(&hints, "{sv}", "desktop-entry",
                          g_variant_new_string(APPLICATION_ID));
    g_autofree char* escaped = g_markup_escape_text(body, -1);
    g_autofree char* exe = g_file_read_link("/proc/self/exe", nullptr);
    g_autofree char* dir = g_path_get_dirname(exe ? exe : ".");
    g_autofree char* icon = g_build_filename(
        dir, "data", "flutter_assets", "assets", "images", "icon.png", nullptr);
    auto* args = g_variant_new("(susss^asa{sv}i)", "GektusClashX", id_, icon,
                               title, escaped, actions, &hints, -1);
    g_dbus_connection_call(bus_, kService, kPath, kService, "Notify", args,
                           G_VARIANT_TYPE("(u)"), G_DBUS_CALL_FLAGS_NONE, 3000,
                           nullptr, callback, data);
  }

  void Finish(GAsyncResult* result) {
    g_autoptr(GVariant) reply =
        g_dbus_connection_call_finish(bus_, result, nullptr);
    if (reply) {
      g_variant_get(reply, "(u)", &id_);
    } else {
      Cancel();
    }
  }

 private:
  static void Signal(GDBusConnection*, const gchar*, const gchar*, const gchar*,
                     const gchar* name, GVariant* args, gpointer data) {
    auto* self = static_cast<DesktopNotices*>(data);
    if (!self->id_ || !self->channel_) return;
    guint id;
    if (g_str_equal(name, "NotificationClosed") &&
        g_variant_is_of_type(args, G_VARIANT_TYPE("(uu)"))) {
      g_variant_get_child(args, 0, "u", &id);
      if (self->id_ == id) self->id_ = 0;
    } else if (g_str_equal(name, "ActionInvoked") &&
               g_variant_is_of_type(args, G_VARIANT_TYPE("(us)"))) {
      const char* action;
      g_variant_get(args, "(u&s)", &id, &action);
      if (id != self->id_ || !g_str_equal(action, "default")) return;
      g_autoptr(FlValue) target = fl_value_new_string(self->target_.c_str());
      self->Cancel();
      fl_method_channel_invoke_method(self->channel_, "tap", target, nullptr,
                                      nullptr, nullptr);
    }
  }

  GDBusConnection* bus_;
  FlMethodChannel* channel_;
  guint subscription_;
  guint id_ = 0;
  std::string target_;
};

using Owner = std::shared_ptr<DesktopNotices>;
struct Pending {
  Owner notices;
  FlMethodCall* call;
};

void Handle(FlMethodChannel*, FlMethodCall* call, gpointer data) {
  auto& notices = *static_cast<Owner*>(data);
  const auto* name = fl_method_call_get_name(call);
  if (g_str_equal(name, "show")) {
    auto* args = fl_method_call_get_args(call);
    auto text = [args](const char* key) {
      return fl_value_get_string(fl_value_lookup_string(args, key));
    };
    auto* pending = new Pending{notices, FL_METHOD_CALL(g_object_ref(call))};
    notices->Show(text("title"), text("body"), text("target"),
                  [](GObject*, GAsyncResult* result, gpointer data) {
                    std::unique_ptr<Pending> request(static_cast<Pending*>(data));
                    request->notices->Finish(result);
                    fl_method_call_respond_success(request->call, nullptr, nullptr);
                    g_object_unref(request->call);
                  }, pending);
  } else if (g_str_equal(name, "cancel")) {
    notices->Cancel();
    fl_method_call_respond_success(call, nullptr, nullptr);
  } else {
    fl_method_call_respond_not_implemented(call, nullptr);
  }
}
}  // namespace

void register_desktop_notices(FlView* view, GApplication* application) {
  auto* bus = g_application_get_dbus_connection(application);
  if (!bus) return;
  auto* messenger = fl_engine_get_binary_messenger(fl_view_get_engine(view));
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel = fl_method_channel_new(
      messenger, "com.gektus.clashx/desktop-notices", FL_METHOD_CODEC(codec));
  auto* owner = new Owner(std::make_shared<DesktopNotices>(bus, channel));
  fl_method_channel_set_method_call_handler(channel, Handle, owner,
      [](gpointer data) {
        std::unique_ptr<Owner> notices(static_cast<Owner*>(data));
        (*notices)->Detach();
      });
}
