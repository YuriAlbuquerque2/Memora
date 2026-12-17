# JNI looks up Kotlin's Function1.invoke(Object):Object by its interface signature.
# Keep both the interface method and generated lambda bridge implementations intact.
-keep interface kotlin.jvm.functions.Function1 { *; }
-keep class * implements kotlin.jvm.functions.Function1 { *; }
