package com.ihelpmaybe.pulseglance.phone

import android.content.Context
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.ihelpmaybe.pulseglance.GlanceClient
import com.ihelpmaybe.pulseglance.WatchlistStore
import java.util.concurrent.TimeUnit

class GlanceRefreshWorker(
    appContext: Context,
    params: WorkerParameters,
) : CoroutineWorker(appContext, params) {
    override suspend fun doWork(): Result {
        return try {
            val watchlist = WatchlistStore.load(applicationContext)
            PulseGlanceWidget.push(applicationContext, GlanceClient.load(watchlist))
            Result.success()
        } catch (_: Exception) {
            Result.retry()
        }
    }

    companion object {
        private const val UNIQUE = "pulse-glance-refresh"

        fun schedule(context: Context) {
            val request = PeriodicWorkRequestBuilder<GlanceRefreshWorker>(30, TimeUnit.MINUTES)
                .setConstraints(
                    Constraints.Builder()
                        .setRequiredNetworkType(NetworkType.CONNECTED)
                        .build(),
                )
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                UNIQUE,
                ExistingPeriodicWorkPolicy.KEEP,
                request,
            )
        }
    }
}
