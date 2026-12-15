#include "FactGroupOwnershipTest.h"
#include "FactGroup.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QPointer>
#include <QtQml/QJSEngine>
#include <QtQml/QQmlEngine>
#include <QtTest/QTest>

namespace {
class TestFactGroup : public FactGroup
{
public:
    TestFactGroup() : FactGroup(0) {}
    using FactGroup::_addFact;
    using FactGroup::_addFactGroup;
};
}

void FactGroupOwnershipTest::_borrowedObjectsSurviveQmlCollection()
{
    // Use parentless heap objects so a regression fails safely instead of
    // attempting to free the embedded members used by vehicle FactGroups.
    QPointer<Fact> value = new Fact(0, QStringLiteral("speed"), FactMetaData::valueTypeDouble);
    QPointer<TestFactGroup> child = new TestFactGroup;
    TestFactGroup root;
    child->_addFact(value, QStringLiteral("speed"));
    root._addFact(value, QStringLiteral("speed"));
    root._addFactGroup(child, QStringLiteral("gps"));

    bool cppOwned = true;
    bool survived = true;
    {
        QJSEngine engine;
        QQmlEngine::setObjectOwnership(&root, QQmlEngine::CppOwnership);
        engine.globalObject().setProperty(QStringLiteral("telemetry"), engine.newQObject(&root));
        for (int page = 0; page < 10 && value && child; ++page) {
            const QJSValue result = engine.evaluate(QStringLiteral(
                "(function() {"
                "  var direct = telemetry.getFact('speed');"
                "  var group = telemetry.getFactGroup('gps');"
                "  var nested = telemetry.getFact('gps.speed');"
                "  return direct === nested && group.getFact('speed') === direct;"
                "})()"));
            QVERIFY2(!result.isError(), qPrintable(result.toString()));
            QVERIFY(result.toBool());
            cppOwned = cppOwned
                && QQmlEngine::objectOwnership(value) == QQmlEngine::CppOwnership
                && QQmlEngine::objectOwnership(child) == QQmlEngine::CppOwnership;
            engine.collectGarbage();
            QCoreApplication::sendPostedEvents(nullptr, QEvent::DeferredDelete);
            survived = survived && value && child;
            if (value) {
                value->setRawValue(page);
                QCOMPARE(value->rawValue().toInt(), page);
            }
        }
    }
    QCoreApplication::sendPostedEvents(nullptr, QEvent::DeferredDelete);
    survived = survived && value && child;
    delete child.data();
    delete value.data();
    QVERIFY2(cppOwned, "QML took ownership of a borrowed Fact or FactGroup");
    QVERIFY2(survived, "QML garbage collection deleted C++ telemetry objects");
}
