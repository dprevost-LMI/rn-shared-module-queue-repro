package com.rn89

import android.util.Log
import com.facebook.react.ReactPackage
import com.facebook.react.bridge.*
import com.facebook.react.modules.core.DeviceEventManagerModule
import com.facebook.react.uimanager.ViewManager
import java.util.concurrent.Executors

class QPSlow(ctx: ReactApplicationContext) : ReactContextBaseJavaModule(ctx) {
  override fun getName() = "QPSlow"
  @ReactMethod fun slow(ms: Double, p: Promise) { Log.i("QPTHREAD", "QPSlow.slow on " + Thread.currentThread().name + " t=" + System.currentTimeMillis()); Thread.sleep(ms.toLong()); p.resolve(1) }
}

class QPVictim(ctx: ReactApplicationContext) : ReactContextBaseJavaModule(ctx) {
  override fun getName() = "QPVictim"
  @ReactMethod fun ping(p: Promise) { Log.i("QPTHREAD", "QPVictim.ping on " + Thread.currentThread().name + " t=" + System.currentTimeMillis()); p.resolve(1) }
}

// Workaround candidate: module does its work on its own executor and resolves from there.
class QPSlowOwn(ctx: ReactApplicationContext) : ReactContextBaseJavaModule(ctx) {
  private val ex = Executors.newSingleThreadExecutor()
  override fun getName() = "QPSlowOwn"
  @ReactMethod fun slow(ms: Double, p: Promise) { ex.execute { Thread.sleep(ms.toLong()); p.resolve(1) } }
}

class QPMain(ctx: ReactApplicationContext) : ReactContextBaseJavaModule(ctx) {
  override fun getName() = "QPMain"
  @ReactMethod fun ping(p: Promise) { p.resolve(1) }
  @ReactMethod fun addListener(n: String) {}
  @ReactMethod fun removeListeners(c: Double) {}
  @ReactMethod fun scheduleEvent(ms: Double) {
    Thread {
      Thread.sleep(ms.toLong())
      val m = Arguments.createMap(); m.putDouble("sentAt", System.currentTimeMillis().toDouble())
      reactApplicationContext.getJSModule(DeviceEventManagerModule.RCTDeviceEventEmitter::class.java).emit("qpEvent", m)
    }.start()
  }
  @ReactMethod fun report(json: String) { Log.i("QPRESULT", json.replace("\n", " ")) }
}

class QPPackage : ReactPackage {
  override fun createNativeModules(c: ReactApplicationContext): List<NativeModule> =
      listOf(QPSlow(c), QPVictim(c), QPSlowOwn(c), QPMain(c))
  override fun createViewManagers(c: ReactApplicationContext): List<ViewManager<*, *>> = emptyList()
}
