// Namespaced Header

#ifndef __NS_SYMBOL
// We need to have multiple levels of macros here so that __NAMESPACE_PREFIX_ is
// properly replaced by the time we concatenate the namespace prefix.
#define __NS_REWRITE(ns, symbol) ns ## _ ## symbol
#define __NS_BRIDGE(ns, symbol) __NS_REWRITE(ns, symbol)
#define __NS_SYMBOL(symbol) __NS_BRIDGE(MEIQIA, symbol)
#endif


// Classes

#ifndef LevelMeterState
#define LevelMeterState __NS_SYMBOL(LevelMeterState)
#endif

//functions
#ifndef inputBufferHandler
#define inputBufferHandler __NS_SYMBOL(inputBufferHandler)
#endif
