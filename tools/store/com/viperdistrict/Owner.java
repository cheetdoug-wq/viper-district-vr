package com.viperdistrict;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import com.meta.horizon.platform.ovr.Core;
import com.meta.horizon.platform.ovr.Error;
import com.meta.horizon.platform.ovr.requests.Entitlements;
import com.meta.horizon.platform.ovr.requests.Request;

/** Asks the Meta store whether this player owns the game. Only in the Store build. */
public final class Owner {
	private static volatile int state = 0; // 0 waiting, 1 owns it, 2 doesn't, or the store couldn't be asked
	private static volatile String why = "";

	private Owner() {}

	public static void start(final Context context, final String appId) {
		final Handler main = new Handler(Looper.getMainLooper());
		main.post(new Runnable() {
			@Override
			public void run() {
				try {
					Core.asyncInitialize(appId, context.getApplicationContext());
					Request<?> r = Entitlements.getIsViewerEntitled();
					r.onSuccess(ok -> state = 1);
					r.onError((Request.Handler<Error>) e -> fail(e == null ? "no reason given" : e.getMessage()));
					pump(main);
				} catch (Throwable t) {
					fail(t.toString());
				}
			}
		});
	}

	private static void pump(final Handler main) {
		main.postDelayed(new Runnable() {
			@Override
			public void run() {
				try {
					Request.runCallbacks();
				} catch (Throwable t) {
					fail(t.toString());
				}
				if (state == 0) {
					main.postDelayed(this, 100);
				}
			}
		}, 100);
	}

	private static void fail(String reason) {
		why = String.valueOf(reason);
		state = 2;
		Log.w("ViperOwner", "not confirmed: " + why);
	}

	public static int state() {
		return state;
	}

	public static String why() {
		return why;
	}
}
